begin;
CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare e text:=lower(trim(new.email)); n text; t text; existing public.employee_access;
begin
 perform pg_advisory_xact_lock(82461005);
 if e is null or length(e)>254 or e !~ '^[^@[:space:]]+@[^@[:space:]]+$' then raise exception 'Email inválido'; end if;
 select * into existing from public.employee_access where email=e;
 -- Reserved account can be created through the Auth dashboard, but is always
 -- pending until the project owner explicitly approves its actual UUID.
 if found and existing.role='admin' then
   if new.raw_app_meta_data->>'ata_signup'='pilot-v060' then raise exception 'Conta reservada; procure o administrador do projeto'; end if;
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
end$function$
;
revoke all on function public.handle_new_user() from public,anon,authenticated;
commit;