-- Compras Via ATA FRC V0.5.0 — instalação inicial unificada.
-- Executar uma única vez, no SQL Editor de um projeto NOVO e vazio.
-- Se já instalou o esquema, não execute este arquivo: consulte IMPLANTACAO.md.
-- Nenhum e-mail pessoal, senha ou preço institucional consta neste arquivo.
begin;
do $guard$
begin
 if to_regclass('public.profiles') is not null or to_regclass('public.products') is not null or to_regclass('public.orders') is not null or to_regclass('public.employee_access') is not null then
  raise exception 'Projeto contém tabelas do portal; instalação inicial cancelada. Utilize migrações.';
 end if;
end
$guard$;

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

create table public.employee_access (
 email text primary key check(email=lower(trim(email)) and email ~ '^[^@[:space:]]+@[^@[:space:]]+$'),
 full_name text not null check(length(trim(full_name)) between 1 and 200),
 team text not null check(length(trim(team)) between 1 and 200),
 role text not null check(role in ('user','admin')),
 enabled boolean not null default true,
 updated_at timestamptz not null default now()
);
alter table public.employee_access enable row level security;
revoke all on public.employee_access from anon, authenticated;
grant select on public.employee_access to authenticated;
-- Preserve existing accounts during migration.
insert into public.employee_access(email,full_name,team,role,enabled)
select lower(email),coalesce(nullif(trim(full_name),''),email),coalesce(nullif(trim(team),''),'A definir'),role,approved
from public.profiles on conflict(email) do nothing;
create or replace function public.is_approved() returns boolean
language sql stable security definer set search_path='' as $$
select exists(select 1 from public.profiles p join auth.users u on u.id=p.id
 join public.employee_access e on e.email=lower(u.email)
 where p.id=auth.uid() and u.email_confirmed_at is not null
 and lower(p.email)=lower(u.email) and p.approved and e.enabled
 and p.role=e.role)
$$;
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path='' as $$
select public.is_approved() and exists(select 1 from public.profiles where id=auth.uid() and role='admin')
$$;
create policy employee_access_admin_read on public.employee_access for select to authenticated using(public.is_admin());
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path='' as $$
declare e public.employee_access;
begin
 select * into e from public.employee_access where email=lower(new.email) and enabled;
 if not found then raise exception 'E-mail não autorizado pelo administrador'; end if;
 if not exists(select 1 from public.allowed_domains where domain=lower(split_part(new.email,'@',2))) then raise exception 'Domínio não autorizado'; end if;
 insert into public.profiles(id,email,full_name,team,role,approved)
 values(new.id,e.email,e.full_name,e.team,e.role,e.enabled);
 return new;
end$$;
-- Não permitir alterações diretas de perfil; toda alteração passa pela função auditada.
drop policy if exists profile_admin_update on public.profiles;
revoke update on public.profiles from authenticated;
revoke update(team,approved) on public.profiles from authenticated;
create table public.employee_access_audit (
 id bigint generated always as identity primary key,
 actor uuid not null references auth.users(id),
 email text not null,
 before_state jsonb,
 after_state jsonb not null,
 created_at timestamptz not null default now()
);
alter table public.employee_access_audit enable row level security;
revoke all on public.employee_access_audit from anon,authenticated;
grant select on public.employee_access_audit to authenticated;
create policy audit_admin_read on public.employee_access_audit for select to authenticated using(public.is_admin());
create function public.save_employee_access(p_email text,p_name text,p_team text,p_role text,p_enabled boolean)
returns void language plpgsql security definer set search_path='' as $$
declare e text:=lower(trim(p_email)); old_row jsonb; new_row jsonb; own_email text;
begin
 -- Serialize role changes, then check authorization again.
 perform pg_advisory_xact_lock(82461005);
 if not public.is_admin() then raise exception 'Acesso administrativo necessário'; end if;
 if e is null or e !~ '^[^@[:space:]]+@[^@[:space:]]+$' or p_name is null or length(trim(p_name)) not between 1 and 200 or p_team is null or length(trim(p_team)) not between 1 and 200 or p_role is null or p_role not in ('user','admin') or p_enabled is null then raise exception 'Cadastro inválido'; end if;
 if not exists(select 1 from public.allowed_domains where domain=split_part(e,'@',2)) then raise exception 'Domínio institucional não autorizado'; end if;
 select lower(email) into own_email from auth.users where id=auth.uid();
 if own_email=e and (not p_enabled or p_role<>'admin') then raise exception 'Não é possível bloquear ou remover seu próprio perfil administrativo'; end if;
 select to_jsonb(a) into old_row from public.employee_access a where email=e;
 insert into public.employee_access(email,full_name,team,role,enabled) values(e,trim(p_name),trim(p_team),p_role,p_enabled)
 on conflict(email) do update set full_name=excluded.full_name,team=excluded.team,role=excluded.role,enabled=excluded.enabled,updated_at=now();
 update public.profiles set full_name=trim(p_name),team=trim(p_team),role=p_role,approved=p_enabled where lower(email)=e;
 select to_jsonb(a) into new_row from public.employee_access a where email=e;
 insert into public.employee_access_audit(actor,email,before_state,after_state) values(auth.uid(),e,old_row,new_row);
end$$;
revoke all on function public.save_employee_access(text,text,text,text,boolean) from public,anon;
grant execute on function public.save_employee_access(text,text,text,text,boolean) to authenticated;
-- Bind RPC order creation to the same verified-email access rule.
create or replace function public.submit_order(lines jsonb) returns uuid language plpgsql security definer set search_path='' as $$
declare me public.profiles; p public.products; line jsonb; oid uuid; q int; c text; s text; 
begin
if not public.is_approved() then raise exception 'Conta não autorizada ou e-mail não confirmado'; end if;
select * into me from public.profiles where id=auth.uid() and approved;
if not found or trim(me.team)='' then raise exception 'Usuário não liberado ou equipe não vinculada'; end if;
if lines is null or jsonb_typeof(lines)<>'array' or jsonb_array_length(lines) not between 1 and 500 then raise exception 'Carrinho inválido'; end if;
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

-- Verificação estrutural antes do commit; falha reverte toda a instalação.
do $verify$
declare t text;
begin
 foreach t in array array['allowed_domains','profiles','products','team_settings','orders','order_items','order_year_counters','employee_access','employee_access_audit'] loop
  if not exists(select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relname=t and c.relrowsecurity) then
   raise exception 'RLS ausente na tabela %',t;
  end if;
 end loop;
 if has_table_privilege('anon','public.orders','SELECT') or has_table_privilege('anon','public.employee_access','SELECT') or has_table_privilege('authenticated','public.employee_access','INSERT') or has_table_privilege('authenticated','public.employee_access','UPDATE') then
  raise exception 'Permissões excessivas detectadas; instalação cancelada';
 end if;
 if has_function_privilege('anon','public.submit_order(jsonb)','EXECUTE') or has_function_privilege('anon','public.save_employee_access(text,text,text,text,boolean)','EXECUTE') then
  raise exception 'RPC privilegiada exposta; instalação cancelada';
 end if;
end
$verify$;

alter table public.profiles add column if not exists phone text not null default '' check(length(phone)<=40);
alter table public.profiles add column if not exists avatar text not null default '' check(length(avatar)<=450000 and (avatar='' or avatar ~ '^data:image/(jpeg|png);base64,[A-Za-z0-9+/=]+$'));
alter table public.profiles add column if not exists registered_at timestamptz not null default now();
-- A public registration is always a pending requester; no email or metadata grants admin.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path='' as $$
declare e text:=lower(trim(new.email)); n text; t text; existing public.employee_access;
begin
 perform pg_advisory_xact_lock(82461005);
 if e is null or length(e)>254 or e !~ '^[^@[:space:]]+@[^@[:space:]]+$' then raise exception 'Email inválido'; end if;
 select * into existing from public.employee_access where email=e;
 -- Reserved account can be created through the Auth dashboard, but is always
 -- pending until the project owner explicitly approves its actual UUID.
 if found and existing.role='admin' then
   if new.raw_app_meta_data->>'ata_signup'='pilot-v060' or new.email_confirmed_at is null then raise exception 'Conta reservada; procure o administrador do projeto'; end if;
   insert into public.profiles(id,email,full_name,team,role,approved) values(new.id,e,existing.full_name,existing.team,'user',false);
   return new;
 end if;
 if new.raw_app_meta_data->>'ata_signup' is distinct from 'pilot-v060' then raise exception 'Use o cadastro do portal'; end if;
 if (select count(*) from public.profiles where registered_at>now()-interval '24 hours')>=30 then raise exception 'Limite de cadastro piloto atingido'; end if;
 n:=left(trim(coalesce(new.raw_user_meta_data->>'full_name','')),200);
 if n='' then n:='Novo usuário'; end if;
 t:=coalesce(existing.team,'A definir');
 insert into public.employee_access(email,full_name,team,role,enabled) values(e,n,t,'user',false)
 on conflict(email) do update set full_name=excluded.full_name,role='user',enabled=false,updated_at=now();
 insert into public.profiles(id,email,full_name,team,role,approved) values(new.id,e,n,t,'user',false);
 return new;
end$$;
revoke all on function public.handle_new_user() from public,anon,authenticated;
create or replace function public.save_employee_access(p_email text,p_name text,p_team text,p_role text,p_enabled boolean) returns void
language plpgsql security definer set search_path='' as $$
declare e text:=lower(trim(p_email)); old_row jsonb; new_row jsonb; own_email text;
begin
 perform pg_advisory_xact_lock(82461005);
 if not public.is_admin() then raise exception 'Acesso administrativo necessário'; end if;
 if e is null or length(e)>254 or e !~ '^[^@[:space:]]+@[^@[:space:]]+$' or p_name is null or length(trim(p_name)) not between 1 and 200 or p_team is null or length(trim(p_team)) not between 1 and 200 or p_role is null or p_role not in ('user','admin') or p_enabled is null then raise exception 'Cadastro inválido'; end if;
 select lower(email) into own_email from auth.users where id=auth.uid();
 if own_email=e and (not p_enabled or p_role<>'admin') then raise exception 'Não é possível bloquear ou remover seu próprio perfil administrativo'; end if;
 if p_enabled and p_role='user' and lower(trim(p_team))='a definir' then raise exception 'Vincule uma equipe antes de liberar'; end if;
 if p_role='admin' and not exists(select 1 from public.profiles where lower(email)=e and role='admin') then raise exception 'O piloto possui um administrador existente; não é permitido promover outras contas'; end if;
 select to_jsonb(a) into old_row from public.employee_access a where email=e;
 insert into public.employee_access(email,full_name,team,role,enabled) values(e,trim(p_name),trim(p_team),p_role,p_enabled)
 on conflict(email) do update set full_name=excluded.full_name,team=excluded.team,role=excluded.role,enabled=excluded.enabled,updated_at=now();
 update public.profiles set full_name=trim(p_name),team=trim(p_team),role=p_role,approved=p_enabled where lower(email)=e;
 select to_jsonb(a) into new_row from public.employee_access a where email=e;
 insert into public.employee_access_audit(actor,email,before_state,after_state) values(auth.uid(),e,old_row,new_row);
end$$;
revoke all on function public.save_employee_access(text,text,text,text,boolean) from public,anon;
grant execute on function public.save_employee_access(text,text,text,text,boolean) to authenticated;
create or replace function public.save_my_profile(p_name text,p_phone text,p_avatar text) returns void
language plpgsql security definer set search_path='' as $$
declare e text;
begin
 if auth.uid() is null then raise exception 'Sessão necessária'; end if;
 if p_name is null or length(trim(p_name)) not between 1 and 200 or p_phone is null or length(p_phone)>40 or p_phone !~ '^[0-9+(). /-]*$' or p_avatar is null or length(p_avatar)>450000 or (p_avatar<>'' and p_avatar !~ '^data:image/(jpeg|png);base64,[A-Za-z0-9+/=]+$') then raise exception 'Dados do perfil inválidos'; end if;
 perform pg_advisory_xact_lock(82461005);
 update public.profiles set full_name=trim(p_name),phone=trim(p_phone),avatar=p_avatar where id=auth.uid() returning email into e;
 if not found then raise exception 'Perfil não encontrado'; end if;
 update public.employee_access set full_name=trim(p_name),updated_at=now() where email=lower(e);
end$$;
revoke all on function public.save_my_profile(text,text,text) from public,anon,authenticated;
grant execute on function public.save_my_profile(text,text,text) to authenticated;
create or replace function public.admin_account_activity() returns table(user_id uuid,created_at timestamptz,last_sign_in_at timestamptz)
language sql stable security definer set search_path='' as $$
select u.id,u.created_at,u.last_sign_in_at from auth.users u join public.profiles p on p.id=u.id where public.is_admin()
$$;
revoke all on function public.admin_account_activity() from public,anon,authenticated;
grant execute on function public.admin_account_activity() to authenticated;
-- Retire abandoned activation infrastructure only when empty; preserve any historical records.

revoke all on function public.handle_new_user() from public,anon,authenticated;
commit;