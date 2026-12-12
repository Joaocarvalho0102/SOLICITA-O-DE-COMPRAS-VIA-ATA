-- V0.5.0 — controle de acesso por e-mail previamente autorizado.
-- Executar após o schema.sql (novo projeto) ou após a migração anual OC (projeto existente).
begin;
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

commit;
