-- Частина 4, кейс 5: переведення частини команди на Pro.
-- Orion Group (org 1), червень 2026: 60 Basic по 30, сплачено 1620 (група 100 місць, знижка 10%).
-- З 16.06 працівники 4, 5, 6 переходять на Pro по 90. Перехід застосовується лише після підтвердженої доплати.
-- Сам рахунок на доплату веде частина 5 (Денис), тут оплата позначається статусом заявки.
-- Потрібен schema/06_function_prorate.sql (view period_costs).

-- Блок 1. Перехід (кілька змін в одній транзакції).
-- Очікуємо: до оплати UPDATE 0; після оплати позиції 1 (Basic 60, до 16.06, 0 людей),
-- 5001 (Basic 57, 57 людей), 5002 (Pro 3, 3 людей); доплата 81.
-- На захисті можна замість rollback виконати commit, щоб зміни лишились (потім перезапустити базу).
begin;

-- 1. Заявка: 3 людини на Pro з 16.06
insert into quantity_changes (id, operation_key, source_item_id, requested_by, quantity_moved, effective_on, status, requested_at)
values (5001, 'case5-upgrade', 1, 1, 3, '2026-06-16', 'requested', '2026-06-15 10:00:00+00');
insert into change_members (change_id, member_id) values (5001, 4), (5001, 5), (5001, 6);

-- 2. Без оплати позиція не змінюється. Очікуємо UPDATE 0.
update subscription_items set effective_to = '2026-06-16'
where id = 1 and exists (select 1 from quantity_changes where id = 5001 and status = 'paid');

-- 3. Доплату підтверджено, тепер позиція змінюється. Очікуємо UPDATE 1 і UPDATE 1.
update quantity_changes set status = 'paid' where id = 5001 and status = 'requested';
update subscription_items set effective_to = '2026-06-16'
where id = 1 and exists (select 1 from quantity_changes where id = 5001 and status = 'paid');

-- 4. Нові позиції з 16.06: 57 Basic і 3 Pro
insert into subscription_items (id, source_item_id, period_id, plan_version_id, quantity, agreed_unit_price, effective_from, effective_to, status)
values (5001, 1, 1, 1, 57, 30.00, '2026-06-16', '2026-07-01', 'active'),
       (5002, 1, 1, 2, 3, 90.00, '2026-06-16', '2026-07-01', 'active');

-- 5. Місця: старі закриваємо (історія лишається), нові відкриваємо. Люди із заявки на Pro, решта на Basic.
update seat_allocations set released_at = '2026-06-16 00:00:00+00', released_by = 1
where item_id = 1 and released_at is null;

insert into seat_allocations (id, item_id, member_id, access_tier, allocated_by, allocated_at)
select 20000 + sa.member_id,
       case when cm.member_id is not null then 5002 else 5001 end,
       sa.member_id,
       case when cm.member_id is not null then 'Pro' else 'Basic' end,
       1, '2026-06-16 00:00:00+00'
from seat_allocations sa
left join change_members cm on cm.change_id = 5001 and cm.member_id = sa.member_id
where sa.item_id = 1;

-- 6. Заявка виконана
update quantity_changes set target_item_id = 5002, approved_by = 1, status = 'applied', applied_at = '2026-06-16 00:00:00+00'
where id = 5001 and status = 'paid';

-- 7. Перевірка: позиції, люди на них і доплата
select si.id, pv.name as plan, si.quantity, si.effective_from, si.effective_to,
       count(sa.id) filter (where sa.released_at is null) as active_people,
       (select round(cost * 0.9, 2) - 1620 from period_costs where period_id = 1) as extra_to_pay
from subscription_items si
join plan_versions pv on pv.id = si.plan_version_id
left join seat_allocations sa on sa.item_id = si.id
where si.period_id = 1
group by si.id, pv.name
order by si.id;

rollback;

-- Блок 2. Помилка посередині транзакції: відкат скасовує й ті зміни, що вже пройшли.
-- Позицію 1 змінили, а друга команда падає (id 1 уже зайнятий).
-- Очікуємо помилку duplicate key, після rollback позиція 1 знову до 01.07.
begin;
update subscription_items set effective_to = '2026-06-16' where id = 1;
insert into subscription_items (id, source_item_id, period_id, plan_version_id, quantity, agreed_unit_price, effective_from, effective_to, status)
values (1, 1, 1, 2, 3, 90.00, '2026-06-16', '2026-07-01', 'active');
rollback;

select id, quantity, effective_to from subscription_items where id = 1;
