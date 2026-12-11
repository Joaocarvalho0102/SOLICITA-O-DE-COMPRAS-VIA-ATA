-- V0.3: execute uma única vez em um projeto Supabase NOVO.
-- Configure os domínios institucionais autorizados antes de liberar cadastros.
begin;
create table public.allowed_domains(domain text primary key check(domain=lower(domain)));
create table public.profiles(id uuid primary key references auth.users(id) on delete cascade,email text not null,full_name text not null default '',team text not null default '',role text not null default 'user' check(role in ('user','admin')),approved boolean not null default false);
create table public.products(id uuid primary key default gen_random_uuid(),sku text unique not null,name text not null,category text not null,ata text not null default '',oc text not null default '',unit text not null default 'UN',price numeric(14,2) not null check(price>=0),image text not null default '',description text not null default '',colors text not null default '',spec_label text not null default '',spec_options text not null default '',active boolean not null default true);
create table public.team_settings(team text not null,year int not null check(year between 2000 and 2200),budget numeric(16,2) check(budget>=0),logo text not null default '' check(length(logo)<=700000),primary key(team,year));
create sequence public.order_number_seq;
create table public.orders(id uuid primary key default gen_random_uuid(),number text not null unique,user_id uuid not null references public.profiles(id),email text not null,requester text not null,team text not null,status text not null default 'pending' check(status in ('pending','approved','rejected')),created_at timestamptz not null default now());
create table public.order_items(id uuid primary key default gen_random_uuid(),order_id uuid not null references public.orders(id) on delete cascade,product_id uuid not null references public.products(id),sku text not null,name text not null,ata text not null,oc text not null,unit text not null,price numeric(14,2) not null,quantity int not null check(quantity between 1 and 100000),color text not null default '',spec text not null default '');
create index on public.orders(user_id);create index on public.order_items(order_id);
create function public.is_admin() returns boolean language sql stable security definer set search_path='' as $$select exists(select 1 from public.profiles where id=auth.uid() and approved and role='admin')$$;
create function public.is_approved() returns boolean language sql stable security definer set search_path='' as $$select exists(select 1 from public.profiles where id=auth.uid() and approved)$$;
create function public.handle_new_user() returns trigger language plpgsql security definer set search_path='' as $$begin
if not exists(select 1 from public.allowed_domains where domain=lower(split_part(new.email,'@',2))) then raise exception 'Domínio não autorizado'; end if;
insert into public.profiles(id,email,full_name) values(new.id,new.email,left(coalesce(new.raw_user_meta_data->>'full_name',''),200)); return new;end$$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();
alter table public.allowed_domains enable row level security;
alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.team_settings enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
create policy profile_read on public.profiles for select to authenticated using(id=auth.uid() or public.is_admin());
create policy profile_admin_update on public.profiles for update to authenticated using(public.is_admin()) with check(public.is_admin());
create policy product_read on public.products for select to authenticated using(public.is_admin() or (public.is_approved() and active));
create policy product_admin on public.products for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy team_read on public.team_settings for select to authenticated using(public.is_admin() or (public.is_approved() and exists(select 1 from public.profiles p where p.id=auth.uid() and p.team=team_settings.team)));
create policy team_admin on public.team_settings for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy orders_read on public.orders for select to authenticated using(public.is_admin() or (public.is_approved() and user_id=auth.uid()));
create policy orders_admin_update on public.orders for update to authenticated using(public.is_admin()) with check(public.is_admin());
create policy items_read on public.order_items for select to authenticated using(exists(select 1 from public.orders o where o.id=order_items.order_id));
revoke all on public.allowed_domains,public.profiles,public.products,public.team_settings,public.orders,public.order_items from anon,authenticated;
grant select on public.profiles,public.products,public.team_settings,public.orders,public.order_items to authenticated;
grant update(team,approved) on public.profiles to authenticated;
grant insert,update on public.products,public.team_settings to authenticated;
grant update(status) on public.orders to authenticated;
-- Contadores anuais; acesso exclusivo por função do servidor.
create table if not exists public.order_year_counters (
  year integer primary key check(year between 2000 and 2200),
  last_number integer not null check(last_number between 0 and 9999)
);
alter table public.order_year_counters enable row level security;
revoke all on public.order_year_counters from anon, authenticated;
insert into public.order_year_counters(year,last_number) values (2026,0),(2027,0) on conflict(year) do nothing;
-- Se já existirem protocolos OC, inicializar sem renumerá-los.
insert into public.order_year_counters(year,last_number)
select right(number,4)::integer,max(substring(number from 4 for 4)::integer)
from public.orders where number ~ '^OC-[0-9]{4}-20[0-9]{2}$' group by right(number,4)
on conflict(year) do update set last_number=greatest(order_year_counters.last_number,excluded.last_number);
create or replace function public.next_order_oc() returns text
language plpgsql security definer set search_path='' as $$
declare y integer:=extract(year from timezone('America/Cuiaba',now()))::integer; n integer;
begin
  insert into public.order_year_counters as c(year,last_number) values(y,1)
  on conflict(year) do update set last_number=c.last_number+1 where c.last_number<9999
  returning last_number into n;
  if n is null then raise exception 'Limite anual de 9.999 protocolos atingido'; end if;
  return 'OC-'||lpad(n::text,4,'0')||'-'||y::text;
end$$;
revoke all on function public.next_order_oc() from public,anon,authenticated;

create function public.submit_order(lines jsonb) returns uuid language plpgsql security definer set search_path='' as $$
declare me public.profiles; p public.products; line jsonb; oid uuid; q int; c text; s text; 
begin
select * into me from public.profiles where id=auth.uid() and approved;
if not found or trim(me.team)='' then raise exception 'Usuário não liberado ou equipe não vinculada'; end if;
if jsonb_typeof(lines)<>'array' or jsonb_array_length(lines) not between 1 and 500 then raise exception 'Carrinho inválido'; end if;
insert into public.orders(number,user_id,email,requester,team) values(public.next_order_oc(),me.id,me.email,coalesce(nullif(me.full_name,''),me.email),me.team) returning id into oid;
for line in select * from jsonb_array_elements(lines) loop
select * into p from public.products where id=(line->>'product_id')::uuid and active;
if not found then raise exception 'Produto indisponível'; end if;
q=(line->>'quantity')::int;c=coalesce(line->>'color','');s=coalesce(line->>'spec','');
if q is null or q not between 1 and 100000 or length(c)>120 or length(s)>120 then raise exception 'Quantidade ou variante inválida'; end if;
if (trim(p.colors)='' and c<>'') or (trim(p.colors)<>'' and not exists(select 1 from unnest(string_to_array(p.colors,',')) x where trim(x)=c)) then raise exception 'Cor inválida'; end if;
if (trim(p.spec_label)='' and s<>'') or (trim(p.spec_label)<>'' and trim(s)='') or (trim(p.spec_options)<>'' and not exists(select 1 from unnest(string_to_array(p.spec_options,',')) x where trim(x)=s)) then raise exception 'Especificação inválida';end if;
insert into public.order_items(order_id,product_id,sku,name,ata,oc,unit,price,quantity,color,spec) values(oid,p.id,p.sku,p.description||case when p.description='' then p.name else '' end,p.ata,p.oc,p.unit,p.price,q,c,s);
end loop;return oid;end$$;
revoke all on function public.submit_order(jsonb),public.is_admin(),public.is_approved(),public.handle_new_user() from public,anon;
grant execute on function public.submit_order(jsonb),public.is_admin(),public.is_approved() to authenticated;
commit;
-- No SQL Editor, inserir somente domínios autorizados (substitua o exemplo):
-- insert into public.allowed_domains values ('exemplo.invalid');
-- Após confirmar o e-mail institucional do administrador, elevar somente a conta correta:
-- update public.profiles set role='admin', approved=true, team='Administração' where email='admin@exemplo.invalid';
