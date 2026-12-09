-- =====================================================================
-- Update 2: Owner-Bereich (Inhalte entwerfen und veröffentlichen)
-- Einmal im Supabase SQL-Editor ausführen. Man kann es gefahrlos
-- mehrmals ausführen.
-- =====================================================================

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
