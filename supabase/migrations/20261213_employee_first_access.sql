begin;
create table public.employee_activation (
 email text primary key references public.employee_access(email) on delete cascade,
 activation_id uuid not null unique default gen_random_uuid(),
 token_hash text not null check(length(token_hash)=64),
 issued_by uuid not null references auth.users(id),
 issued_at timestamptz not null default now(),
 expires_at timestamptz not null,
 consumed_at timestamptz
);
alter table public.employee_activation enable row level security;
revoke all on public.employee_activation from public,anon,authenticated,service_role;
create function public.issue_employee_activation(p_email text) returns text
language plpgsql security definer set search_path='' as $$
declare e text:=lower(trim(p_email)); code text;
begin
 if not public.is_admin() then raise exception 'Acesso administrativo necessário'; end if;
 if not exists(select 1 from public.employee_access where email=e and enabled) then raise exception 'Funcionário não autorizado'; end if;
 if exists(select 1 from auth.users where lower(email)=e) then raise exception 'Conta já existente. Use o login ou a recuperação oficial de senha.'; end if;
 code:=encode(extensions.gen_random_bytes(24),'hex');
 insert into public.employee_activation(email,token_hash,issued_by,expires_at)
 values(e,encode(extensions.digest(code,'sha256'),'hex'),auth.uid(),now()+interval '24 hours')
 on conflict(email) do update set activation_id=gen_random_uuid(),token_hash=excluded.token_hash,issued_by=excluded.issued_by,issued_at=now(),expires_at=excluded.expires_at,consumed_at=null;
 return code;
end$$;
revoke all on function public.issue_employee_activation(text) from public,anon,authenticated,service_role;
grant execute on function public.issue_employee_activation(text) to authenticated;
create function public.consume_employee_activation(p_email text,p_code text) returns uuid
language plpgsql security definer set search_path='' as $$
declare aid uuid;
begin
 if p_email is null or p_code is null or p_code !~ '^[0-9a-f]{48}$' then return null; end if;
 update public.employee_activation a set consumed_at=now()
 where a.email=lower(trim(p_email)) and a.consumed_at is null and a.expires_at>now()
 and a.token_hash=encode(extensions.digest(p_code,'sha256'),'hex')
 and exists(select 1 from public.employee_access e where e.email=a.email and e.enabled)
 and not exists(select 1 from auth.users u where lower(u.email)=a.email)
 returning a.activation_id into aid;
 return aid;
end$$;
revoke all on function public.consume_employee_activation(text,text) from public,anon,authenticated,service_role;
grant execute on function public.consume_employee_activation(text,text) to service_role;
-- New users must be provisioned through a consumed, matching invitation.
-- Existing accounts and passwords are not modified.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path='' as $$
declare e public.employee_access;
begin
 select * into e from public.employee_access where email=lower(new.email) and enabled;
 if not found then raise exception 'E-mail não autorizado pelo administrador'; end if;
 if not exists(select 1 from public.allowed_domains where domain=lower(split_part(new.email,'@',2))) then raise exception 'Domínio não autorizado'; end if;
 if not exists(select 1 from public.employee_activation a where a.email=e.email
 and a.activation_id::text=new.raw_app_meta_data->>'ata_activation_id'
 and a.consumed_at is not null and a.expires_at>now()) then
 raise exception 'Primeiro acesso requer convite do administrador';
 end if;
 insert into public.profiles(id,email,full_name,team,role,approved) values(new.id,e.email,e.full_name,e.team,e.role,e.enabled);
 return new;
end$$;
revoke all on function public.handle_new_user() from public,anon,authenticated;
commit;