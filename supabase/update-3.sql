-- =====================================================================
-- Update 3: Fragen-Postfach (Fragen an den Owner für den Fragen-Katalog)
-- Einmal im Supabase SQL-Editor ausführen. Gefahrlos wiederholbar.
-- =====================================================================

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
