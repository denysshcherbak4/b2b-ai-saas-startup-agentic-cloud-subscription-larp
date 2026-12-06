-- Частина 4: бізнес-запит.
-- Питання: скільки кожна компанія заплатила за місця, на які за весь час нікого не призначили?
-- Таблиці: subscription_items (що куплено), seat_allocations (хто сидів), subscription_periods,
-- subscriptions, organisations. Join + агрегація по компаніях.
-- Спрощення: місце пакета (Team Bundle) рахуємо як одну позицію; у даних пакетів нема.

select o.name as company,
       count(si.id) as items,
       sum(si.quantity) as seats_bought,
       sum(coalesce(a.assigned, 0)) as seats_assigned,
       sum(si.quantity - coalesce(a.assigned, 0)) as seats_never_used,
       sum((si.quantity - coalesce(a.assigned, 0)) * si.agreed_unit_price) as paid_for_unused
from subscription_items si
join subscription_periods p on p.id = si.period_id
join subscriptions s on s.id = p.subscription_id
join organisations o on o.id = s.recipient_org_id
left join (select item_id, count(distinct member_id) as assigned
           from seat_allocations
           group by item_id) a on a.item_id = si.id
group by o.name
order by paid_for_unused desc, company
limit 10;
