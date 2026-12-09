-- =====================================================================
--  Prüfungsbogen – Datenbank für Supabase
--  Einmal komplett im Supabase "SQL Editor" ausführen (Run).
--  Wer sich als ERSTES mit dem Namen "Azra Taskesen" registriert,
--  wird automatisch Admin und freigegeben. Alle anderen warten auf Freigabe.
-- =====================================================================

-- ---------- Tabellen ----------
create table if not exists public.profiles (
  id            uuid primary key references auth.users(id) on delete cascade,
  benutzername  text not null unique,
  lehrjahr      int  not null default 1 check (lehrjahr between 1 and 4),
  beruf         text not null default 'FI Anwendungsentwicklung',
  rolle         text not null default 'azubi' check (rolle in ('azubi','ausbilder','admin')),
  status        text not null default 'wartet' check (status in ('wartet','freigegeben','gesperrt')),
  apt1          date,
  apt2          date,
  letzter_login timestamptz,
  erstellt      timestamptz not null default now()
);

-- Privater Lernstand (Status, Notizen, Fehler-Gedächtnis …) – nur für die Person selbst
create table if not exists public.lernstand (
  user_id      uuid primary key references public.profiles(id) on delete cascade,
  daten        jsonb not null default '{}'::jsonb,
  aktualisiert timestamptz not null default now()
);

-- Geteilter Fortschritt (Prozente) – Pflicht, für alle Freigegebenen sichtbar
create table if not exists public.fortschritt (
  user_id      uuid primary key references public.profiles(id) on delete cascade,
  daten        jsonb not null default '{}'::jsonb,
  aktualisiert timestamptz not null default now()
);

create table if not exists public.logins (
  id      bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  zeit    timestamptz not null default now()
);
create index if not exists logins_user_zeit on public.logins(user_id, zeit desc);

create table if not exists public.unterlagen (
  id           uuid primary key default gen_random_uuid(),
  owner        uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  titel        text not null,
  fach         text,
  themen       text[] not null default '{}',
  beschreibung text,
  dateipfad    text not null,
  dateiname    text not null,
  typ          text,
  groesse      bigint,
  erstellt     timestamptz not null default now()
);

create table if not exists public.termine (
  id       uuid primary key default gen_random_uuid(),
  owner    uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  titel    text not null,
  art      text,
  fach     text,
  datum    date not null,
  zeit     text,
  notiz    text,
  themen   text[] not null default '{}',
  sichtbar text not null default 'privat' check (sichtbar in ('privat','mit','alle')),
  mit      uuid[] not null default '{}',
  erstellt timestamptz not null default now()
);

create table if not exists public.kudos (
  von uuid not null references public.profiles(id) on delete cascade,
  an  uuid not null references public.profiles(id) on delete cascade,
  tag date not null default current_date,
  primary key (von, an, tag),
  check (von <> an)
);

-- Zähler für KI-Anfragen (Kostenschutz), nur die Edge Function schreibt hier
create table if not exists public.ki_nutzung (
  user_id uuid not null references public.profiles(id) on delete cascade,
  tag     date not null default current_date,
  anzahl  int  not null default 0,
  primary key (user_id, tag)
);

-- ---------- Hilfsfunktionen ----------
create or replace function public.ist_freigegeben() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and status = 'freigegeben');
$$;

create or replace function public.ist_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and status = 'freigegeben' and rolle = 'admin');
$$;

-- ---------- Neues Konto -> Profil anlegen ----------
create or replace function public.neues_konto() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  n text := trim(coalesce(new.raw_user_meta_data->>'benutzername', ''));
  admin_name text := 'Azra Taskesen';
  erster_admin boolean;
  lj int;
begin
  if length(n) < 2 then n := split_part(new.email, '@', 1); end if;
  begin lj := (new.raw_user_meta_data->>'lehrjahr')::int; exception when others then lj := 1; end;
  if lj is null or lj not between 1 and 4 then lj := 1; end if;
  erster_admin := lower(n) = lower(admin_name) and not exists (select 1 from profiles where rolle = 'admin');
  insert into profiles (id, benutzername, lehrjahr, beruf, rolle, status, apt1, apt2)
  values (
    new.id, n, lj,
    coalesce(nullif(new.raw_user_meta_data->>'beruf', ''), 'FI Anwendungsentwicklung'),
    case when erster_admin then 'admin'
         when new.raw_user_meta_data->>'rolle' = 'ausbilder' then 'ausbilder'
         else 'azubi' end,
    case when erster_admin then 'freigegeben' else 'wartet' end,
    nullif(new.raw_user_meta_data->>'apt1', '')::date,
    nullif(new.raw_user_meta_data->>'apt2', '')::date
  );
  return new;
end $$;

drop trigger if exists beim_neuen_konto on auth.users;
create trigger beim_neuen_konto after insert on auth.users
  for each row execute function public.neues_konto();

-- Nur die Admin darf Status, Rolle und Benutzernamen ändern
create or replace function public.schutz_profil() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return new; end if;          -- SQL Editor / Server
  if not public.ist_admin() then
    if new.status is distinct from old.status
       or new.rolle is distinct from old.rolle
       or new.benutzername is distinct from old.benutzername
       or new.id is distinct from old.id then
      raise exception 'Nur die Admin darf Status, Rolle oder Benutzername ändern.';
    end if;
  end if;
  return new;
end $$;

drop trigger if exists profil_schutz on public.profiles;
create trigger profil_schutz before update on public.profiles
  for each row execute function public.schutz_profil();

-- ---------- Row Level Security ----------
alter table public.profiles    enable row level security;
alter table public.lernstand   enable row level security;
alter table public.fortschritt enable row level security;
alter table public.logins      enable row level security;
alter table public.unterlagen  enable row level security;
alter table public.termine     enable row level security;
alter table public.kudos       enable row level security;
alter table public.ki_nutzung  enable row level security;

drop policy if exists "profil lesen"   on public.profiles;
drop policy if exists "profil aendern" on public.profiles;
drop policy if exists "profil loeschen" on public.profiles;
create policy "profil lesen"    on public.profiles for select using (id = auth.uid() or public.ist_freigegeben());
create policy "profil aendern"  on public.profiles for update using (id = auth.uid() or public.ist_admin()) with check (id = auth.uid() or public.ist_admin());
create policy "profil loeschen" on public.profiles for delete using (public.ist_admin());

drop policy if exists "lernstand eigen" on public.lernstand;
create policy "lernstand eigen" on public.lernstand for all using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "fortschritt lesen"     on public.fortschritt;
drop policy if exists "fortschritt schreiben" on public.fortschritt;
drop policy if exists "fortschritt aendern"   on public.fortschritt;
create policy "fortschritt lesen"     on public.fortschritt for select using (public.ist_freigegeben());
create policy "fortschritt schreiben" on public.fortschritt for insert with check (user_id = auth.uid() and public.ist_freigegeben());
create policy "fortschritt aendern"   on public.fortschritt for update using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists "logins lesen"     on public.logins;
drop policy if exists "logins schreiben" on public.logins;
create policy "logins lesen"     on public.logins for select using (user_id = auth.uid() or public.ist_admin());
create policy "logins schreiben" on public.logins for insert with check (user_id = auth.uid());

drop policy if exists "unterlagen lesen"     on public.unterlagen;
drop policy if exists "unterlagen anlegen"   on public.unterlagen;
drop policy if exists "unterlagen aendern"   on public.unterlagen;
drop policy if exists "unterlagen loeschen"  on public.unterlagen;
create policy "unterlagen lesen"    on public.unterlagen for select using (public.ist_freigegeben());
create policy "unterlagen anlegen"  on public.unterlagen for insert with check (owner = auth.uid() and public.ist_freigegeben());
create policy "unterlagen aendern"  on public.unterlagen for update using (owner = auth.uid()) with check (owner = auth.uid());
create policy "unterlagen loeschen" on public.unterlagen for delete using (owner = auth.uid() or public.ist_admin());

drop policy if exists "termine lesen"     on public.termine;
drop policy if exists "termine anlegen"   on public.termine;
drop policy if exists "termine aendern"   on public.termine;
drop policy if exists "termine loeschen"  on public.termine;
create policy "termine lesen"    on public.termine for select using (owner = auth.uid() or (public.ist_freigegeben() and (sichtbar = 'alle' or auth.uid() = any(mit))));
create policy "termine anlegen"  on public.termine for insert with check (owner = auth.uid() and public.ist_freigegeben());
create policy "termine aendern"  on public.termine for update using (owner = auth.uid()) with check (owner = auth.uid());
create policy "termine loeschen" on public.termine for delete using (owner = auth.uid());

drop policy if exists "kudos lesen"   on public.kudos;
drop policy if exists "kudos geben"   on public.kudos;
create policy "kudos lesen" on public.kudos for select using (public.ist_freigegeben());
create policy "kudos geben" on public.kudos for insert with check (von = auth.uid() and public.ist_freigegeben());
-- ki_nutzung: keine Regeln = nur der Server (Edge Function) kommt ran

-- ---------- Datei-Speicher ----------
insert into storage.buckets (id, name, public, file_size_limit)
values ('unterlagen', 'unterlagen', false, 20971520)
on conflict (id) do nothing;

drop policy if exists "dateien lesen"     on storage.objects;
drop policy if exists "dateien hochladen" on storage.objects;
drop policy if exists "dateien loeschen"  on storage.objects;
create policy "dateien lesen" on storage.objects for select
  using (bucket_id = 'unterlagen' and public.ist_freigegeben());
create policy "dateien hochladen" on storage.objects for insert
  with check (bucket_id = 'unterlagen' and public.ist_freigegeben() and (storage.foldername(name))[1] = auth.uid()::text);
create policy "dateien loeschen" on storage.objects for delete
  using (bucket_id = 'unterlagen' and ((storage.foldername(name))[1] = auth.uid()::text or public.ist_admin()));


-- ---------- Zugriff für die App (Data API) ----------
-- Nötig, wenn "Grant API access to new tables automatically" beim Erstellen aus war.
-- Was jemand sehen/ändern darf, regeln trotzdem die RLS-Regeln oben.
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on
  public.profiles, public.lernstand, public.fortschritt, public.logins,
  public.unterlagen, public.termine, public.kudos
  to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant execute on function public.ist_freigegeben(), public.ist_admin() to authenticated;

-- Fertig! Optional: Admin von Hand setzen (falls nötig):
-- update public.profiles set rolle = 'admin', status = 'freigegeben' where benutzername = 'Azra Taskesen';

-- ---------- Owner-Bereich (auch als supabase/update-2.sql) ----------
create table if not exists public.app_inhalt (
  id          text primary key check (id in ('live', 'entwurf')),
  daten       jsonb not null default '{}'::jsonb,
  version     integer not null default 0,
  aktualisiert timestamptz not null default now(),
  von         uuid references auth.users(id) on delete set null
);

alter table public.app_inhalt enable row level security;

drop policy if exists "inhalt live lesen"     on public.app_inhalt;
drop policy if exists "inhalt entwurf lesen"  on public.app_inhalt;
drop policy if exists "inhalt owner anlegen"  on public.app_inhalt;
drop policy if exists "inhalt owner aendern"  on public.app_inhalt;

-- Alle freigegebenen Mitglieder lesen die veröffentlichte Version
create policy "inhalt live lesen"    on public.app_inhalt for select using (id = 'live' and public.ist_freigegeben());
-- Den Entwurf sieht nur der Owner
create policy "inhalt entwurf lesen" on public.app_inhalt for select using (public.ist_admin());
-- Schreiben darf nur der Owner
create policy "inhalt owner anlegen" on public.app_inhalt for insert with check (public.ist_admin());
create policy "inhalt owner aendern" on public.app_inhalt for update using (public.ist_admin()) with check (public.ist_admin());

grant select, insert, update on public.app_inhalt to authenticated;

insert into public.app_inhalt (id, daten, version) values ('live', '{}'::jsonb, 0) on conflict (id) do nothing;
insert into public.app_inhalt (id, daten, version) values ('entwurf', '{}'::jsonb, 0) on conflict (id) do nothing;

-- ---------- Fragen-Postfach (auch als supabase/update-3.sql) ----------
create table if not exists public.fragen_postfach (
  id           uuid primary key default gen_random_uuid(),
  von          uuid not null default auth.uid() references auth.users(id) on delete cascade,
  frage        text not null check (char_length(frage) between 1 and 1000),
  thema        text,
  status       text not null default 'offen' check (status in ('offen', 'beantwortet', 'verworfen')),
  antwort      text,
  erstellt     timestamptz not null default now(),
  beantwortet  timestamptz
);

alter table public.fragen_postfach enable row level security;

drop policy if exists "fragen lesen"    on public.fragen_postfach;
drop policy if exists "fragen senden"   on public.fragen_postfach;
drop policy if exists "fragen owner"    on public.fragen_postfach;
drop policy if exists "fragen loeschen" on public.fragen_postfach;

-- Jede Person sieht ihre eigenen Fragen, der Owner sieht alle
create policy "fragen lesen"    on public.fragen_postfach for select using (von = auth.uid() or public.ist_admin());
-- Freigegebene Mitglieder dürfen Fragen schicken
create policy "fragen senden"   on public.fragen_postfach for insert with check (von = auth.uid() and public.ist_freigegeben());
-- Nur der Owner beantwortet
create policy "fragen owner"    on public.fragen_postfach for update using (public.ist_admin()) with check (public.ist_admin());
create policy "fragen loeschen" on public.fragen_postfach for delete using (von = auth.uid() or public.ist_admin());

grant select, insert, update, delete on public.fragen_postfach to authenticated;

-- ========== Update 4 (auch als supabase/update-4.sql) ==========
-- ---------- Profilbild (Tier/Emoji, Farbe oder kleines Foto) ----------
alter table public.profiles add column if not exists avatar jsonb;

-- ---------- Freunde: wer folgt wem ----------
create table if not exists public.folgen (
  von      uuid not null references auth.users(id) on delete cascade,
  an       uuid not null references auth.users(id) on delete cascade,
  erstellt timestamptz not null default now(),
  primary key (von, an),
  check (von <> an)
);
alter table public.folgen enable row level security;
drop policy if exists "folgen lesen"    on public.folgen;
drop policy if exists "folgen anlegen"  on public.folgen;
drop policy if exists "folgen loeschen" on public.folgen;
create policy "folgen lesen"    on public.folgen for select using (public.ist_freigegeben());
create policy "folgen anlegen"  on public.folgen for insert with check (von = auth.uid() and public.ist_freigegeben());
create policy "folgen loeschen" on public.folgen for delete using (von = auth.uid());
grant select, insert, delete on public.folgen to authenticated;

-- ---------- Notizbuch (privat: nur die eigene Person) ----------
create table if not exists public.notizen (
  id           text primary key default gen_random_uuid()::text,
  besitzer     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  eltern       text references public.notizen(id) on delete cascade,
  typ          text not null check (typ in ('bereich', 'ordner', 'seite')),
  titel        text not null default '',
  inhalt       text not null default '' check (char_length(inhalt) <= 500000),
  position     integer not null default 0,
  farbe        text,
  aktualisiert timestamptz not null default now()
);
create index if not exists notizen_besitzer on public.notizen (besitzer);
alter table public.notizen enable row level security;
drop policy if exists "notizen eigene" on public.notizen;
create policy "notizen eigene" on public.notizen for all
  using (besitzer = auth.uid()) with check (besitzer = auth.uid() and public.ist_freigegeben());
grant select, insert, update, delete on public.notizen to authenticated;

-- ---------- Dateien im Notizbuch (Bilder, PDFs) – privater Speicher ----------
insert into storage.buckets (id, name, public, file_size_limit)
values ('notizen', 'notizen', false, 10485760)
on conflict (id) do nothing;

drop policy if exists "notizen dateien lesen"     on storage.objects;
drop policy if exists "notizen dateien hochladen" on storage.objects;
drop policy if exists "notizen dateien loeschen"  on storage.objects;
create policy "notizen dateien lesen" on storage.objects for select
  using (bucket_id = 'notizen' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "notizen dateien hochladen" on storage.objects for insert
  with check (bucket_id = 'notizen' and (storage.foldername(name))[1] = auth.uid()::text and public.ist_freigegeben());
create policy "notizen dateien loeschen" on storage.objects for delete
  using (bucket_id = 'notizen' and (storage.foldername(name))[1] = auth.uid()::text);
