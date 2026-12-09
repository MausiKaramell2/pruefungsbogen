// Supabase Edge Function "app"
// - aktion "status":            sagt der App, ob die KI eingerichtet ist
// - aktion "ki":                leitet eine KI-Anfrage sicher an Claude (Anthropic) weiter
// - aktion "passwort_reset":    Admin setzt ein neues Passwort für ein Mitglied
// - aktion "benutzer_loeschen": Admin löscht ein Konto komplett
//
// Geheimnisse (Supabase → Edge Functions → Secrets):
//   ANTHROPIC_API_KEY   (nötig für die KI)
//   KI_MODELL           (optional, Standard: claude-sonnet-5-5)
//   KI_LIMIT_PRO_TAG    (optional, Standard: 60 Anfragen pro Person und Tag)
// SUPABASE_URL und die Schlüssel (SUPABASE_PUBLISHABLE_KEYS / SUPABASE_SECRET_KEYS) setzt Supabase automatisch.
// Wichtig: In Supabase bei dieser Funktion "Verify JWT" AUSschalten – die Funktion prüft den Login selbst.

import { createClient } from "jsr:@supabase/supabase-js@2";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const antwort = (daten: unknown, status = 200) =>
  new Response(JSON.stringify(daten), { status, headers: { ...CORS, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return antwort({ fehler: "Nur POST" }, 405);

  const url = Deno.env.get("SUPABASE_URL")!;
  // Neue Schlüssel (sb_publishable_ / sb_secret_) bevorzugen, alte als Ersatz
  const ausJson = (name: string) => {
    try { const o = JSON.parse(Deno.env.get(name) ?? "{}"); return o.default ?? Object.values(o)[0] ?? ""; } catch { return ""; }
  };
  const anon = ausJson("SUPABASE_PUBLISHABLE_KEYS") || Deno.env.get("SUPABASE_ANON_KEY") || "";
  const service = ausJson("SUPABASE_SECRET_KEYS") || Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
  if (!anon || !service) return antwort({ fehler: "Server-Schlüssel fehlen in der Edge Function." }, 500);

  // Wer fragt?
  const nutzerClient = createClient(url, anon, {
    global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
  });
  const { data: { user } } = await nutzerClient.auth.getUser();
  if (!user) return antwort({ fehler: "Bitte zuerst anmelden." }, 401);

  const server = createClient(url, service);
  const { data: profil } = await server.from("profiles").select("status, rolle").eq("id", user.id).single();
  if (!profil || profil.status !== "freigegeben") return antwort({ fehler: "Dein Konto ist noch nicht freigegeben." }, 403);

  let body: Record<string, unknown> = {};
  try { body = await req.json(); } catch { return antwort({ fehler: "Ungültige Anfrage" }, 400); }

  const key = Deno.env.get("ANTHROPIC_API_KEY");

  if (body.aktion === "status") return antwort({ ki: !!key, rolle: profil.rolle });

  if (body.aktion === "ki") {
    if (!key) return antwort({ fehler: "Die KI ist noch nicht eingerichtet." }, 501);

    // Kostenschutz: Tageslimit pro Person
    const limit = Number(Deno.env.get("KI_LIMIT_PRO_TAG") ?? "60");
    const heute = new Date().toISOString().slice(0, 10);
    const { data: zaehler } = await server.from("ki_nutzung").select("anzahl").eq("user_id", user.id).eq("tag", heute).maybeSingle();
    const anzahl = zaehler?.anzahl ?? 0;
    if (anzahl >= limit) return antwort({ fehler: `Tageslimit erreicht (${limit} KI-Anfragen). Morgen geht es weiter.` }, 429);
    await server.from("ki_nutzung").upsert({ user_id: user.id, tag: heute, anzahl: anzahl + 1 });

    const anfrage: Record<string, unknown> = {
      model: Deno.env.get("KI_MODELL") ?? "claude-sonnet-5-5",
      max_tokens: Math.min(Math.max(Number(body.max_tokens) || 2000, 256), 4096),
      messages: Array.isArray(body.messages) ? body.messages : [],
    };
    if (typeof body.system === "string" && body.system) anfrage.system = body.system.slice(0, 30000);
    if (Array.isArray(body.tools) && body.tools.length) anfrage.tools = body.tools.slice(0, 20);

    const r = await fetch("https://api.anthropic.com/v1/messages", {
      method: "POST",
      headers: { "x-api-key": key, "anthropic-version": "2023-06-01", "content-type": "application/json" },
      body: JSON.stringify(anfrage),
    });
    const daten = await r.json();
    if (!r.ok) return antwort({ fehler: daten?.error?.message ?? "KI-Fehler" }, r.status);
    return antwort(daten);
  }

  // Ab hier nur Admin
  if (profil.rolle !== "admin") return antwort({ fehler: "Nur der Owner darf das." }, 403);

  if (body.aktion === "passwort_reset") {
    const id = String(body.user_id ?? "");
    const pw = String(body.passwort ?? "");
    if (pw.length < 8) return antwort({ fehler: "Das Passwort braucht mindestens 8 Zeichen." }, 400);
    const { error } = await server.auth.admin.updateUserById(id, { password: pw });
    if (error) return antwort({ fehler: error.message }, 400);
    return antwort({ ok: true });
  }

  if (body.aktion === "benutzer_loeschen") {
    const id = String(body.user_id ?? "");
    if (id === user.id) return antwort({ fehler: "Du kannst dich nicht selbst löschen." }, 400);
    // Dateien des Mitglieds löschen
    const { data: dateien } = await server.storage.from("unterlagen").list(id, { limit: 1000 });
    if (dateien?.length) await server.storage.from("unterlagen").remove(dateien.map((d) => `${id}/${d.name}`));
    const { error } = await server.auth.admin.deleteUser(id);
    if (error) return antwort({ fehler: error.message }, 400);
    return antwort({ ok: true });
  }

  return antwort({ fehler: "Unbekannte Aktion" }, 400);
});
