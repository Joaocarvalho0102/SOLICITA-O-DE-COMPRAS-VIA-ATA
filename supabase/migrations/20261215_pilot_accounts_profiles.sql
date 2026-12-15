begin;
alter table public.profiles add column if not exists phone text not null default '' check(length(phone)<=40);
alter table public.profiles add column if not exists avatar text not null default '' check(length(avatar)<=450000 and (avatar='' or avatar ~ '^data:image/(jpeg|png);base64,[A-Za-z0-9+/=]+$'));
alter table public.profiles add column if not exists registered_at timestamptz not null default now();
-- A public registration is always a pending requester; no email or metadata grants admin.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path='' as $$
declare e text:=lower(trim(new.email)); n text; t text; existing public.employee_access;
begin
 if new.raw_app_meta_data->>'ata_signup' is distinct from 'pilot-v060' then raise exception 'Use o cadastro do portal'; end if;
 perform pg_advisory_xact_lock(82461005);
 if e is null or length(e)>254 or e !~ '^[^@[:space:]]+@[^@[:space:]]+$' then raise exception 'Email inválido'; end if;
 select * into existing from public.employee_access where email=e;
 if found and existing.role='admin' then raise exception 'Conta reservada; use o login'; end if;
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
revoke all on function public.issue_employee_activation(text) from public,anon,authenticated,service_role;
revoke all on function public.consume_employee_activation(text,text) from public,anon,authenticated,service_role;
commit;