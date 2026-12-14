begin;
-- Restore the original v0.5.1 registration trigger. Preserve all existing accounts and purchases.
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
revoke all on function public.handle_new_user() from public,anon,authenticated;
-- Retain activation history but disable the later invitation flow.
revoke execute on function public.issue_employee_activation(text) from public,anon,authenticated,service_role;
revoke execute on function public.consume_employee_activation(text,text) from public,anon,authenticated,service_role;
commit;