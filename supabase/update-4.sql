-- =====================================================================
-- Update 4: Profilbilder, Freunde (Folgen) und Notizbuch
-- Einmal im Supabase SQL-Editor ausführen. Gefahrlos wiederholbar.
-- =====================================================================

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
