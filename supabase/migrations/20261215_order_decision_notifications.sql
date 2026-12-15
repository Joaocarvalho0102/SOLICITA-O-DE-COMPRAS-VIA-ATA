begin;
create table public.order_decision_notifications (
 order_id uuid primary key references public.orders(id) on delete cascade,
 decision text not null check(decision in ('approved','rejected')),
 created_at timestamptz not null default now(),
 last_attempt_at timestamptz,
 sent_at timestamptz,
 last_error text not null default '' check(length(last_error)<=500)
);
alter table public.order_decision_notifications enable row level security;
revoke all on public.order_decision_notifications from public,anon,authenticated;
grant select on public.order_decision_notifications to authenticated;
grant select,update on public.order_decision_notifications to service_role;
create policy decision_notifications_admin_read on public.order_decision_notifications for select to authenticated using (public.is_admin());
create function public.queue_order_decision() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 if new.status is distinct from old.status then
   if old.status<>'pending' or new.status not in ('approved','rejected') then raise exception 'Uma decisão já registrada não pode ser alterada'; end if;
   insert into public.order_decision_notifications(order_id,decision) values(new.id,new.status);
 end if;
 return new;
end$$;
revoke all on function public.queue_order_decision() from public,anon,authenticated,service_role;
create trigger queue_order_decision after update of status on public.orders for each row execute function public.queue_order_decision();
-- Approvals may only modify status; the request/recipient/amount snapshot stays intact.
revoke update on public.orders from public,anon,authenticated;
grant update(status) on public.orders to authenticated;
-- Existing finalized orders are not emailed retroactively.
commit;