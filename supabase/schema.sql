-- Zhernovyi site: content tables + admin-only writes.
-- Run once in Supabase -> SQL Editor. Safe to re-run.

create table if not exists public.tiles (
  slug       text primary key,
  name       text,                         -- brand name; empty = use category label (lk)
  lk         text,                         -- category key for the label when name is empty
  types      text[] not null default '{}', -- shoot types this block belongs to (filter chips)
  size       text not null default 'p' check (size in ('p','P','l','L')), -- p small portrait, P big portrait, l wide, L extra wide
  area       text,                         -- optional pinned grid position "row / col / row / col"
  sort       int  not null default 0,
  visible    boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.items (
  id         bigint generated always as identity primary key,
  tile       text not null references public.tiles(slug) on delete cascade on update cascade,
  file       text not null,                -- base path/URL; site adds -t.webp / .webp (.mp4 for video)
  type       text not null default 'i' check (type in ('i','v')),
  cat        text not null default 'campaign',
  shot_date  date,
  caption    text,
  aspect     numeric,
  sort       int  not null default 0,
  visible    boolean not null default true,
  is_cover   boolean not null default false
);
create index if not exists items_tile_idx on public.items(tile, sort);

create table if not exists public.site_texts (
  key   text not null,
  lang  text not null check (lang in ('en','uk')),
  value text not null,
  primary key (key, lang)
);

create table if not exists public.site_images (
  key text primary key,                    -- hero | measurements | about
  url text not null
);

create table if not exists public.site_params (
  key   text primary key,                  -- height | chest | waist | hips | shoes
  value text not null,                     -- number shown in the big metric
  imp   text                               -- imperial text next to it
);

-- who may edit: add your login e-mail below (the user itself is created in Authentication -> Users)
create table if not exists public.admins (email text primary key);

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins where lower(email) = lower(coalesce(auth.jwt() ->> 'email', '')))
$$;

alter table public.tiles       enable row level security;
alter table public.items       enable row level security;
alter table public.site_texts  enable row level security;
alter table public.site_images enable row level security;
alter table public.site_params enable row level security;
alter table public.admins      enable row level security;   -- no policies: not readable through the API

drop policy if exists tiles_read  on public.tiles;
drop policy if exists tiles_write on public.tiles;
create policy tiles_read  on public.tiles for select using (visible or public.is_admin());
create policy tiles_write on public.tiles for all    using (public.is_admin()) with check (public.is_admin());

drop policy if exists items_read  on public.items;
drop policy if exists items_write on public.items;
create policy items_read  on public.items for select using (visible or public.is_admin());
create policy items_write on public.items for all    using (public.is_admin()) with check (public.is_admin());

drop policy if exists texts_read  on public.site_texts;
drop policy if exists texts_write on public.site_texts;
create policy texts_read  on public.site_texts for select using (true);
create policy texts_write on public.site_texts for all    using (public.is_admin()) with check (public.is_admin());

drop policy if exists images_read  on public.site_images;
drop policy if exists images_write on public.site_images;
create policy images_read  on public.site_images for select using (true);
create policy images_write on public.site_images for all    using (public.is_admin()) with check (public.is_admin());


drop policy if exists params_read  on public.site_params;
drop policy if exists params_write on public.site_params;
create policy params_read  on public.site_params for select using (true);
create policy params_write on public.site_params for all    using (public.is_admin()) with check (public.is_admin());

-- API grants (needed when "Grant API access to new tables automatically" is off)
grant usage on schema public to anon, authenticated;
grant select on public.tiles, public.items, public.site_texts, public.site_images, public.site_params to anon, authenticated;
grant insert, update, delete on public.tiles, public.items, public.site_texts, public.site_images, public.site_params to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant execute on function public.is_admin() to anon, authenticated;

-- photo storage (public read, admin-only upload/delete)
insert into storage.buckets (id, name, public) values ('portfolio', 'portfolio', true)
  on conflict (id) do update set public = true;

drop policy if exists portfolio_insert on storage.objects;
drop policy if exists portfolio_update on storage.objects;
drop policy if exists portfolio_delete on storage.objects;
create policy portfolio_insert on storage.objects for insert to authenticated with check (bucket_id = 'portfolio' and public.is_admin());
create policy portfolio_update on storage.objects for update to authenticated using (bucket_id = 'portfolio' and public.is_admin());
create policy portfolio_delete on storage.objects for delete to authenticated using (bucket_id = 'portfolio' and public.is_admin());

-- >>> put YOUR e-mail here (the one you will log in with), then run:
-- insert into public.admins (email) values ('you@example.com') on conflict do nothing;
