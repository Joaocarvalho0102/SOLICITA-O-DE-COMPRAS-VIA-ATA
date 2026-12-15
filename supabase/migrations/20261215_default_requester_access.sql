begin;
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path='' as $$
declare e text:=lower(trim(new.email)); n text; t text; existing public.employee_access; can_access boolean;
begin
 perform pg_advisory_xact_lock(82461005);
 if e is null or length(e)>254 or e !~ '^[^@[:space:]]+@[^@[:space:]]+$' then raise exception 'Email inválido'; end if;
 select * into existing from public.employee_access where email=e;
 if found and existing.role='admin' then
   raise exception 'Conta administrativa reservada; procure o proprietário do projeto';
 end if;
 if (select count(*) from public.profiles where registered_at>now()-interval '24 hours')>=30 then raise exception 'Limite de cadastro piloto atingido'; end if;
 n:=left(trim(coalesce(new.raw_user_meta_data->>'full_name','')),200);
 if n='' then n:=coalesce(existing.full_name,'Novo usuário'); end if;
 t:=coalesce(existing.team,'A definir');
 -- Default to standard requester access. Retain explicit administrative blocks.
 can_access:=not(coalesce(existing.enabled,false)=false and exists(
   select 1 from public.employee_access_audit a where a.email=e and a.after_state->>'enabled'='false'
 ));
 insert into public.employee_access(email,full_name,team,role,enabled) values(e,n,t,'user',can_access)
 on conflict(email) do update set full_name=excluded.full_name,role='user',enabled=excluded.enabled,updated_at=now();
 insert into public.profiles(id,email,full_name,team,role,approved) values(new.id,e,n,t,'user',can_access);
 return new;
end$$;
revoke all on function public.handle_new_user() from public,anon,authenticated;
-- Release existing pending users, but not accounts explicitly blocked by an administrator.
with eligible as (
 select p.id,e.email from public.profiles p join auth.users u on u.id=p.id
 join public.employee_access e on e.email=lower(u.email)
 where p.role='user' and e.role='user' and not p.approved and not e.enabled
 and lower(p.email)=lower(u.email) and u.email_confirmed_at is not null
 and not exists(select 1 from public.employee_access_audit a where a.email=e.email and a.after_state->>'enabled'='false')
), enabled_accounts as (
 update public.employee_access e set enabled=true,updated_at=now()
 from eligible x where e.email=x.email returning x.id
)
update public.profiles p set approved=true from enabled_accounts a where p.id=a.id and p.role='user';
commit;