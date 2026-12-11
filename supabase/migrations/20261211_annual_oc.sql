-- Aplicar somente se o esquema anterior já estiver instalado. Não altera protocolos históricos.
begin;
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
create or replace function public.submit_order(lines jsonb) returns uuid language plpgsql security definer set search_path='' as $$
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

commit;
