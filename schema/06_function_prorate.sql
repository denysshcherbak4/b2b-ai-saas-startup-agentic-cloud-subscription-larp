create or replace function prorate(qty int, price numeric, d_from date, d_to date, p_start date, p_end date)
returns numeric language sql immutable
as $$ select qty * price * (d_to - d_from) / (p_end - p_start) $$;

create or replace view period_costs as
select p.id as period_id, s.recipient_org_id as org_id, p.starts_on, p.ends_on,
       sum(prorate(i.quantity, i.agreed_unit_price, i.effective_from, i.effective_to, p.starts_on, p.ends_on)) as cost
from subscription_periods p
join subscriptions s on s.id = p.subscription_id
join subscription_items i on i.period_id = p.id
group by p.id, s.recipient_org_id, p.starts_on, p.ends_on;