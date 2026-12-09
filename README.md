# Prüfungsbogen – Lern-App für das Azubi-Team

Eine Web-App im iOS-Stil zum Lernen für **APT 1** und **APT 2** (Fachinformatiker/innen).

- Konto mit **Name + Passwort** (kein Claude-Konto nötig)
- Der **Owner** (zuerst Azra Taskesen) gibt neue Mitglieder frei und veröffentlicht Inhalte im **Owner-Bereich**
- Rollen: **Azubi**, **AbBa** (Ausbildungsbeauftragte/r), **Owner**
- Fortschritt in Prozent (geschafft / lerne / schwierig / offen), **Team-Rennen** (Teilen ist Pflicht)
- Login-Verlauf, Lernplan, Kalender mit geteilten Klausuren, Unterlagen-Gruppenprojekt
- Karteikarten, **Fahrschule** (10 schnelle Fragen + IHK-Note), IHK-Archiv, **KI-Probeprüfungen mit 90-Minuten-Uhr**
- **KI-Coach** mit Modi (weiter, Lernen, Fahrschule, Probe AP1/GA1/GA2/WiSo, Code, Schwächen) und Fotos von alten Tests
- **Mein Lernplan**: Themen selbst auswählen, abhaken, Wiederholungen zählen
- Themenliste als CSV, Markdown oder JSON herunterladen

**So ist es aufgebaut:**

| Teil | Wo | Kosten |
|---|---|---|
| App (dieser Code) | GitHub Pages | kostenlos |
| Konten, Datenbank, Dateien | Supabase (Server in Frankfurt) | kostenlos (Free Plan) |
| KI (optional) | Anthropic API über Supabase | kostet pro Anfrage |

> **Wichtig:** Das GitHub-Repository ist öffentlich. Darin liegt **nur Code** – niemals Daten, PDFs oder Geheimnisse.
> Die Daten liegen geschützt bei Supabase.

---

## Schritt 1 – Supabase-Projekt anlegen

1. Auf <https://supabase.com> ein kostenloses Konto erstellen.
2. **New project**: Name z. B. `pruefungsbogen`, Region **Central EU (Frankfurt)**, ein sicheres Datenbank-Passwort wählen und **gut aufheben**.
3. Warten, bis das Projekt fertig ist (ca. 2 Minuten).

## Schritt 2 – Datenbank einrichten

1. In Supabase links **SQL Editor** → **New query**.
2. Den ganzen Inhalt von `supabase/schema.sql` hineinkopieren → **Run**.
3. Es soll „Success“ erscheinen.

## Schritt 3 – Anmeldung einstellen

1. Links **Authentication** → **Sign In / Providers** (oder **Providers**) → **Email**.
2. **Enable Email provider**: an.
3. **Confirm email**: **AUS** (wichtig! Die App benutzt Namen statt echter E-Mail-Adressen).
4. Speichern.
5. Unter **Authentication → Sign In / Providers** muss **Allow new users to sign up** an sein.

## Schritt 4 – `config.js` ausfüllen

1. In Supabase: **Project Settings → API** (oder **Data API** / **API Keys**).
2. Kopiere **Project URL** und den **anon public** Schlüssel.
3. Öffne `config.js` und ersetze `https://DEIN-PROJEKT.supabase.co` und `DEIN-ANON-KEY`.

> Der **anon**-Schlüssel darf öffentlich sein. Den **service_role**-Schlüssel **niemals** in GitHub speichern!

## Schritt 5 – Code auf GitHub

1. Auf <https://github.com> → **New repository**, Name z. B. `pruefungsbogen`, **Public**.
2. **Add file → Upload files** → alle Dateien und Ordner aus diesem Projekt hineinziehen
   (auch `.github`, `.nojekyll`, `.gitignore` – bei versteckten Dateien hilft **GitHub Desktop**).
3. **Commit changes**.

## Schritt 6 – Im Web veröffentlichen (GitHub Pages)

1. Im Repository: **Settings → Pages**.
2. **Source: Deploy from a branch**, Branch **main**, Ordner **/ (root)** → **Save**.
3. Nach 1–2 Minuten steht oben die Adresse, z. B. `https://DEINNAME.github.io/pruefungsbogen/`.
4. In Supabase: **Authentication → URL Configuration → Site URL** = diese Adresse.

## Schritt 7 – Dein Owner-Konto

1. Öffne die Adresse → **Konto erstellen**.
2. Name genau: **Azra Taskesen** → du wirst automatisch **Owner** und bist freigegeben. Später kannst du unter **Mehr → Mitglieder** eine andere Person zum Owner machen.
3. Tipp: Auf dem iPhone in Safari **Teilen → Zum Home-Bildschirm** – dann sieht es aus wie eine echte App.

## Schritt 8 – Kolleg/innen einladen

1. Schicke ihnen die Adresse.
2. Sie erstellen ein Konto (Name + Passwort) und sehen „Fast geschafft!“.
3. Du gehst auf **Mehr → Mitglieder** und tippst **Freigeben** (oder **Ablehnen**).
4. Rollen: **Azubi**, **AbBa** = Ausbildungsbeauftragte/r (sieht „Wer braucht Unterstützung?“), **Owner**.

## Schritt 8b – Owner-Bereich einrichten (einmal)

1. Supabase → **SQL Editor** → **New query**.
2. Inhalt von `supabase/update-2.sql` einfügen → **Run**.
3. In der App: **Mehr → Owner-Bereich**. Dort änderst du Ankündigung, Funktionen (an/aus), neue Themen, Texte, Fahrschul-Fragen und KI-Regeln.
4. Alles wird erst als **Entwurf** gesichert. Mit **Vorschau** siehst nur du die Änderungen. Mit **Veröffentlichen** bekommen es alle (spätestens nach 90 Sekunden).

## Schritt 8c – Fragen-Postfach einrichten (einmal)

Der **Fragen-Katalog** im KI-Tab funktioniert sofort und kostenlos: Er hat fertige Antworten zu allen Themen
(erklären, einfacher, Beispiele, Englisch, Eselsbrücke, typische Fehler, Prüfungsfrage).
Damit Mitglieder neue Fragen an den Owner schicken können:

1. Supabase → **SQL Editor** → **New query** → Inhalt von `supabase/update-3.sql` einfügen → **Run**.
2. Neue Fragen erscheinen unter **Mehr → Owner-Bereich → Offene Fragen**.
3. Antworten: selbst schreiben **oder** „Alle offenen Fragen für Claude kopieren“ → bei Claude einfügen →
   die JSON-Antwort bei „Antworten von Claude einfügen“ einfügen → **Veröffentlichen**.

Außerdem kann jede Person mit **„Eigene KI“** ihr eigenes Claude-, ChatGPT- oder Copilot-Abo nutzen
(Coach-Text mit Lernstand wird kopiert) oder ein **KI-Paket** für ein Claude-Projekt herunterladen.

## Schritt 8d – Profile, Freunde und Notizbuch einrichten (einmal)

1. Supabase → **SQL Editor** → **New query** → Inhalt von `supabase/update-4.sql` einfügen → **Run**.
2. Danach gibt es für alle: **Profilbilder**, **Freunde (Folgen)** mit Profilseiten und das private **Notizbuch**
   (Bereiche, Ordner, Seiten mit Text, Bildern und PDFs – Dateien liegen im privaten Speicher „notizen“).

Weitere Funktionen ohne Einrichtung: **Desktop-Ansicht** mit Seitenleiste, **Lernplan-Kalender** (Themen auf Tage ziehen,
Stunden planen, Lernuhr), **Probeklausuren ohne KI** (die App erzeugt neue Zahlen und Formulierungen) und **Quick Check**.

## Schritt 9 – KI einschalten (optional, kostet Geld)

Ohne diesen Schritt funktioniert alles außer KI-Probeprüfungen, KI-Assistent,
Passwort-zurücksetzen und Konto-löschen durch den Owner.

1. Auf <https://console.anthropic.com> ein Konto erstellen, Guthaben aufladen, **API Key** erzeugen.
   Lege dort am besten ein **monatliches Limit** fest.
2. In Supabase: **Edge Functions → Deploy a new function → Via Editor**.
   Name: **`app`**. Inhalt von `supabase/functions/app/index.ts` hineinkopieren → **Deploy**.
   Danach bei der Funktion **Details → „Verify JWT“ / „Enforce JWT verification“ ausschalten** und speichern.
   (Die Funktion prüft den Login selbst. Mit den neuen Supabase-Schlüsseln klappt es sonst nicht.)
3. **Edge Functions → Secrets** (oder **Project Settings → Edge Functions**) → neues Secret:
   - `ANTHROPIC_API_KEY` = dein Schlüssel
   - optional `KI_LIMIT_PRO_TAG` = z. B. `40` (Anfragen pro Person und Tag, Standard 60)
   - optional `KI_MODELL` = Modellname (Standard `claude-sonnet-5-5`)
4. App neu laden → unter **KI** erscheint der Assistent.

> Der KI-Schlüssel liegt nur bei Supabase, nie im Browser und nie in GitHub.

## Schritt 10 – Automatisches Backup auf GitHub

Jeden Sonntag macht GitHub ein **verschlüsseltes** Backup der Datenbank.

1. In Supabase oben **Connect** → **Session pooler** → den `postgresql://…`-Text kopieren,
   `[YOUR-PASSWORD]` durch dein Datenbank-Passwort aus Schritt 1 ersetzen.
2. In GitHub: **Settings → Secrets and variables → Actions → New repository secret**:
   - `SUPABASE_DB_URL` = der Text aus 1.
   - `BACKUP_PASSWORT` = ein langes, neues Passwort nur für Backups (aufschreiben!)
3. **Actions → Datenbank-Backup → Run workflow** zum Testen.
4. Das Backup liegt unter dem Lauf bei **Artifacts** (90 Tage).
   Entschlüsseln: `gpg -d backup-JJJJ-MM-TT.tar.gz.gpg > backup.tar.gz`

Hochgeladene Dateien (PDFs) sind nicht im Datenbank-Backup – bewahre die Originale auf.

---

## Häufige Fragen

**Passwort vergessen?** Der Owner: **Mehr → Mitglieder → Person → Passwort zurücksetzen** (braucht Schritt 9).

**Supabase-Projekt „pausiert“?** Kostenlose Projekte schlafen nach 7 Tagen ohne Nutzung ein. In Supabase auf **Restore** klicken.

**Ohne Server ausprobieren?** Seite öffnen → **Demo ausprobieren**. Alles bleibt dann nur in diesem Browser.

**Code ändern?** `index.html` bearbeiten → auf GitHub hochladen → nach 1 Minute ist es online.

## Datenschutz

- Server in der EU (Frankfurt).
- Passwörter werden von Supabase sicher gehasht gespeichert – auch der Owner kann sie nicht lesen.
- Geteilt werden nur Fortschritts-Prozente, Anzahl Prüfungen, letzter Lerntag. Notizen und Fehler bleiben privat.
- Jedes Mitglied stimmt beim Registrieren zu. Konten kann der Owner komplett löschen.

## Dateien

```
index.html                     die App (HTML, CSS, JavaScript)
config.js                      deine Supabase-Daten
supabase/schema.sql            Datenbank + Sicherheitsregeln (komplett)
supabase/update-2.sql          Nachtrag: Owner-Bereich (für bestehende Projekte)
supabase/update-3.sql          Nachtrag: Fragen-Postfach
supabase/update-4.sql          Nachtrag: Profilbilder, Freunde, Notizbuch
supabase/functions/app/index.ts  Server-Funktion (KI, Passwort-Reset)
.github/workflows/backup.yml   wöchentliches verschlüsseltes Backup
.nojekyll / .gitignore         Hilfsdateien für GitHub
```
