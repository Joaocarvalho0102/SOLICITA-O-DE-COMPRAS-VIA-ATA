begin;
alter table public.orders add column revision integer not null default 0 check(revision>=0);
create table public.order_revision_audit(
 id bigint generated always as identity primary key,
 order_id uuid not null references public.orders(id),
 actor uuid not null references auth.users(id),
 revision integer not null check(revision>0),
 before_items jsonb not null,
 after_items jsonb not null,
 created_at timestamptz not null default now(),
 unique(order_id,revision)
);
alter table public.order_revision_audit enable row level security;
revoke all on public.order_revision_audit from public,anon,authenticated;
grant select on public.order_revision_audit to authenticated;
create policy order_revision_admin_read on public.order_revision_audit for select to authenticated using(public.is_admin());
create function public.revise_pending_order(p_order_id uuid,p_revision integer,p_items jsonb) returns integer
language plpgsql security definer set search_path='' as $$
declare o public.orders; before_rows jsonb; after_rows jsonb; line jsonb; item_id uuid; qty integer; seen uuid[]:=array[]::uuid[]; new_rev integer;
begin
 if auth.uid() is null or not public.is_admin() then raise exception 'Acesso administrativo necessário'; end if;
 select * into o from public.orders where id=p_order_id for update;
 if not found or o.status<>'pending' then raise exception 'Apenas solicitações pendentes podem ser editadas'; end if;
 if p_revision is null or p_revision<>o.revision then raise exception 'Solicitação alterada em outra sessão. Reabra para atualizar'; end if;
 if p_items is null or jsonb_typeof(p_items)<>'array' then raise exception 'Lista de itens inválida'; end if;
 if jsonb_array_length(p_items) not between 1 and 500 then raise exception 'Mantenha pelo menos um item ou recuse a solicitação'; end if;
 select coalesce(jsonb_agg(to_jsonb(i) order by i.id),'[]'::jsonb) into before_rows from public.order_items i where i.order_id=o.id;
 for line in select value from jsonb_array_elements(p_items) loop
   if jsonb_typeof(line)<>'object' or jsonb_typeof(line->'quantity') is distinct from 'number' or coalesce(line->>'quantity','') !~ '^[1-9][0-9]{0,5}$' then raise exception 'Quantidade inválida'; end if;
   qty:=(line->>'quantity')::integer;
   if qty>100000 then raise exception 'Quantidade inválida'; end if;
   item_id:=(line->>'id')::uuid;
   if item_id is null or item_id=any(seen) or not exists(select 1 from public.order_items where id=item_id and order_id=o.id) then raise exception 'Item inválido ou repetido'; end if;
   seen:=array_append(seen,item_id);
   update public.order_items set quantity=qty where id=item_id and order_id=o.id;
 end loop;
 delete from public.order_items where order_id=o.id and not(id=any(seen));
 select jsonb_agg(to_jsonb(i) order by i.id) into after_rows from public.order_items i where i.order_id=o.id;
 if before_rows=after_rows then return o.revision; end if;
 update public.orders set revision=revision+1 where id=o.id returning revision into new_rev;
 insert into public.order_revision_audit(order_id,actor,revision,before_items,after_items) values(o.id,auth.uid(),new_rev,before_rows,after_rows);
 return new_rev;
end$$;
revoke all on function public.revise_pending_order(uuid,integer,jsonb) from public,anon,authenticated;
grant execute on function public.revise_pending_order(uuid,integer,jsonb) to authenticated;
commit;