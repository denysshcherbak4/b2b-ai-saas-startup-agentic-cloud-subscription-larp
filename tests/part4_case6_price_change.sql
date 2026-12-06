-- Частина 4, кейс 6: два переходи та зміна прайсу посеред місяця.
-- Працівник 65 (Orion Analytics, org 2), червень 2026 (30 днів): Basic у дні 1-10, Pro у дні 11-20, знову Basic 21-30.
-- Ціни 30 і 90. З 16-го новий Pro коштує 120, але погоджений працівнику Pro зберігає ціну 90.
-- Правило: ціна фіксується в позиції (agreed_unit_price) у момент переходу, оновлення прайсу її не змінює.
-- Дані не змінюються (rollback).

-- Очікуємо: вартість 10 + 30 + 10 = 50, вже сплачено 30, доплата 20.
-- Після оновлення прайсу перерахунок дає ті самі 50. Якби брали ціну з прайсу, вийшло б 60.
begin;

-- 1. Три позиції одного місця: Basic -> Pro -> Basic (кожна наступна посилається на попередню)
insert into subscription_items (id, source_item_id, period_id, plan_version_id, quantity, agreed_unit_price, effective_from, effective_to, status)
values (5401, null, 2, 1, 1, 30.00, '2026-06-01', '2026-06-11', 'active'),
       (5402, 5401, 2, 2, 1, 90.00, '2026-06-11', '2026-06-21', 'active'),
       (5403, 5402, 2, 1, 1, 30.00, '2026-06-21', '2026-07-01', 'active');

-- 2. Вартість за погодженими цінами
select sum(prorate(i.quantity, i.agreed_unit_price, i.effective_from, i.effective_to, p.starts_on, p.ends_on)) as cost,
       30 as already_paid,
       sum(prorate(i.quantity, i.agreed_unit_price, i.effective_from, i.effective_to, p.starts_on, p.ends_on)) - 30 as extra_to_pay
from subscription_items i
join subscription_periods p on p.id = i.period_id
where i.id in (5401, 5402, 5403);

-- 3. З 16.06 новий прайс на Pro: 120 (нова версія плану, стара знімається з продажу)
update plan_versions set on_sale_to = '2026-06-16' where id = 2;
insert into plan_versions (id, plan_code, name, kind, basic_seats, pro_seats, version_no, list_price, terms, on_sale_from)
values (5401, 'PRO', 'Pro', 'individual', 0, 1, 2, 120.00, 'Monthly price per Pro seat', '2026-06-16');

-- 4. Перерахунок після оновлення прайсу: погоджена ціна vs ціна з поточного прайсу
select sum(prorate(i.quantity, i.agreed_unit_price, i.effective_from, i.effective_to, p.starts_on, p.ends_on)) as cost_agreed_price,
       sum(prorate(i.quantity,
                   case when i.plan_version_id = 2 then 120.00 else i.agreed_unit_price end,
                   i.effective_from, i.effective_to, p.starts_on, p.ends_on)) as cost_if_list_price
from subscription_items i
join subscription_periods p on p.id = i.period_id
where i.id in (5401, 5402, 5403);

rollback;
