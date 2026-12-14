-- Banco da sincronização (Supabase). Para criar um repertório novo, gere um código e grave só o hash:
--   insert into private.spaces (code_hash) values (encode(sha256(convert_to('CÓDIGO', 'UTF8')), 'hex'));

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table private.spaces (
  id bigint generated always as identity primary key,
  code_hash text not null unique,
  seq bigint not null default 0,
  created_at timestamptz not null default now()
);

create table private.items (
  space_id bigint not null references private.spaces(id) on delete cascade,
  kind text not null check (kind in ('song', 'list')),
  id text not null check (id ~ '^[A-Za-z0-9_-]{1,40}$'),
  data jsonb,
  deleted boolean not null default false,
  updated_at bigint not null,
  seq bigint not null,
  primary key (space_id, kind, id)
);
create index items_space_seq on private.items (space_id, seq);

alter table private.spaces enable row level security;
alter table private.items enable row level security;
revoke all on all tables in schema private from public, anon, authenticated;

-- Recebe as mudanças do aparelho e devolve o que mudou desde p_since.
-- Vale a edição mais recente (updated_at). A trava em spaces garante a ordem de seq.
create function public.sync_repertorio(p_code text, p_since bigint default 0, p_items jsonb default '[]'::jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_space bigint;
  v_seq bigint;
  v_item jsonb;
  v_rows jsonb;
  v_cursor bigint;
begin
  select s.id, s.seq into v_space, v_seq
    from private.spaces s
   where s.code_hash = encode(sha256(convert_to(coalesce(p_code, ''), 'UTF8')), 'hex')
     for update;
  if not found then
    raise exception 'codigo_invalido';
  end if;
  if jsonb_typeof(p_items) is distinct from 'array'
     or jsonb_array_length(p_items) > 200
     or octet_length(p_items::text) > 4000000 then
    raise exception 'dados_invalidos';
  end if;

  for v_item in select value from jsonb_array_elements(p_items) loop
    v_seq := v_seq + 1;
    insert into private.items as i (space_id, kind, id, data, deleted, updated_at, seq)
    values (
      v_space, v_item->>'kind', v_item->>'id',
      case when (v_item->>'deleted')::boolean then null else v_item->'data' end,
      coalesce((v_item->>'deleted')::boolean, false),
      (v_item->>'u')::bigint, v_seq
    )
    on conflict (space_id, kind, id) do update
      set data = excluded.data, deleted = excluded.deleted,
          updated_at = excluded.updated_at, seq = excluded.seq
      where excluded.updated_at > i.updated_at;
  end loop;

  if jsonb_array_length(p_items) > 0 then
    if (select count(*) from private.items where space_id = v_space) > 10000 then
      raise exception 'limite_atingido';
    end if;
    update private.spaces set seq = v_seq where id = v_space;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object('kind', t.kind, 'id', t.id, 'data', t.data,
           'deleted', t.deleted, 'u', t.updated_at) order by t.seq), '[]'::jsonb), max(t.seq)
    into v_rows, v_cursor
    from (select * from private.items
           where space_id = v_space and seq > coalesce(p_since, 0)
           order by seq limit 300) t;

  return jsonb_build_object('items', v_rows, 'cursor', coalesce(v_cursor, p_since, 0),
                            'more', jsonb_array_length(v_rows) = 300);
end;
$$;

revoke all on function public.sync_repertorio(text, bigint, jsonb) from public, authenticated;
grant execute on function public.sync_repertorio(text, bigint, jsonb) to anon;
