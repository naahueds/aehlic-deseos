-- Public wish lists are opt-in and expose only book titles and authors.
create table if not exists public.aehlic_public_wishlists (
  owner_id uuid primary key references auth.users (id) on delete cascade,
  share_id uuid not null unique,
  books jsonb not null default '[]'::jsonb
    check (jsonb_typeof(books) = 'array'),
  updated_at timestamptz not null default now()
);

alter table public.aehlic_public_wishlists enable row level security;
revoke all on table public.aehlic_public_wishlists from public, anon, authenticated;

create or replace function public.aehlic_set_public_wishlist(
  p_share_id uuid,
  p_books jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  account_id uuid := auth.uid();
  safe_books jsonb;
  result_updated_at timestamptz;
begin
  if account_id is null then raise exception 'Inicia sesión para publicar tu lista de deseos.'; end if;
  if p_share_id is null then raise exception 'El enlace público no es válido.'; end if;
  if p_books is null or jsonb_typeof(p_books) is distinct from 'array' then
    raise exception 'La lista de deseos no tiene un formato válido.';
  end if;
  if jsonb_array_length(p_books) > 300 then
    raise exception 'La lista pública no puede superar los 300 libros.';
  end if;
  if exists (
    select 1
    from jsonb_array_elements(p_books) as entry(item)
    where jsonb_typeof(entry.item) is distinct from 'object'
      or jsonb_typeof(entry.item->'title') is distinct from 'string'
      or jsonb_typeof(entry.item->'author') is distinct from 'string'
      or length(trim(entry.item->>'title')) = 0
      or length(entry.item->>'title') > 200
      or length(entry.item->>'author') > 160
  ) then
    raise exception 'La lista contiene un título o autor no válido.';
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'title', trim(entry.item->>'title'),
        'author', trim(entry.item->>'author')
      ) order by entry.ordinality
    ),
    '[]'::jsonb
  )
  into safe_books
  from jsonb_array_elements(p_books) with ordinality as entry(item, ordinality);

  insert into public.aehlic_public_wishlists (owner_id, share_id, books, updated_at)
  values (account_id, p_share_id, safe_books, clock_timestamp())
  on conflict (owner_id) do update
    set share_id = excluded.share_id,
        books = excluded.books,
        updated_at = excluded.updated_at
  returning updated_at into result_updated_at;

  return jsonb_build_object('ok', true, 'updated_at', result_updated_at);
end;
$$;

create or replace function public.aehlic_remove_public_wishlist(p_share_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then raise exception 'Inicia sesión para quitar tu lista pública.'; end if;
  if p_share_id is null then raise exception 'El enlace público no es válido.'; end if;

  delete from public.aehlic_public_wishlists
  where owner_id = auth.uid() and share_id = p_share_id;

  return jsonb_build_object('ok', true);
end;
$$;

create or replace function public.aehlic_get_public_wishlist(p_share_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('books', w.books, 'updated_at', w.updated_at)
  from public.aehlic_public_wishlists w
  where w.share_id = p_share_id
$$;

revoke all on function public.aehlic_set_public_wishlist(uuid, jsonb) from public;
revoke all on function public.aehlic_remove_public_wishlist(uuid) from public;
revoke all on function public.aehlic_get_public_wishlist(uuid) from public;
grant execute on function public.aehlic_set_public_wishlist(uuid, jsonb) to authenticated;
grant execute on function public.aehlic_remove_public_wishlist(uuid) to authenticated;
grant execute on function public.aehlic_get_public_wishlist(uuid) to anon, authenticated;
