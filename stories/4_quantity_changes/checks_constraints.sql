-- Частина 4: обмеження для quantity_changes і перевірки, що порушення відхиляється.
-- Самі обмеження chk_quantity_moved_positive і chk_source_or_target створює schema/02_constraints.sql.
-- Кожен блок виконуємо окремо (виділити і запустити). Блок "порушення" закінчується помилкою,
-- після неї обов'язковий rollback. Кожен блок закінчується rollback, тож база після тесту не змінюється.

-- Правило 1: кількість у заявці більша за нуль. Напрямок задають source_item_id і target_item_id.

-- 1а. Правильна заявка проходить (зменшити купівлю на 5: target_item_id порожній). Очікуємо рядки 1 і 6001.
begin;
insert into quantity_changes (id, operation_key, source_item_id, target_item_id, requested_by, quantity_moved, effective_on, status, requested_at)
values (6001, 'test-ok', 1, null, 1, 5, '2026-07-01', 'requested', '2026-06-15 10:00:00+00');
select id, quantity_moved from quantity_changes order by id;
rollback;

-- 1б. Порушення відхиляється. Очікуємо помилку: violates check constraint "chk_quantity_moved_positive".
begin;
insert into quantity_changes (id, operation_key, source_item_id, target_item_id, requested_by, quantity_moved, effective_on, status, requested_at)
values (6002, 'test-bad', 1, null, 1, -5, '2026-07-01', 'requested', '2026-06-15 10:00:00+00');
rollback;

-- Правило 2: у заявці хоча б одна з колонок source_item_id і target_item_id не порожня.
-- Зменшити: source є, target порожній. Докупити: source порожній, target є. Перенести: обидві є.

-- 2а. Усі три види заявки проходять. Очікуємо рядки 1, 6003, 6004, 6005.
begin;
insert into quantity_changes (id, operation_key, source_item_id, target_item_id, requested_by, quantity_moved, effective_on, status, requested_at)
values (6003, 'ok-reduce', 1, null, 1, 2, '2026-07-01', 'requested', '2026-06-15 10:00:00+00'),
       (6004, 'ok-add', null, 3, 1, 2, '2026-07-01', 'requested', '2026-06-15 10:00:00+00'),
       (6005, 'ok-move', 1, 3, 1, 2, '2026-07-01', 'requested', '2026-06-15 10:00:00+00');
select id, source_item_id, target_item_id from quantity_changes order by id;
rollback;

-- 2б. Заявка без source і без target відхиляється. Очікуємо помилку: violates check constraint "chk_source_or_target".
begin;
insert into quantity_changes (id, operation_key, source_item_id, target_item_id, requested_by, quantity_moved, effective_on, status, requested_at)
values (6006, 'bad-both-null', null, null, 1, 2, '2026-07-01', 'requested', '2026-06-15 10:00:00+00');
rollback;

-- Правило 3: місць видано не більше, ніж куплено. Перевіряємо запитом (без тригера).
-- Ємність за рівнем: Basic = quantity * basic_seats, Pro = quantity * pro_seats (для пакета 20 і 1 на одиницю).
-- Спершу блокуємо позицію (for update), щоб ніхто інший не змінив її місця, поки ми перевіряємо.
-- Який рядок блокувати (позицію чи договір), узгоджуємо з командою.
-- Мінус підходу: прямий insert в обхід цього запиту перевірку не проходить.

-- 3а. Місце є: позиція 2 (39 Basic, 0 зайнято). Очікуємо 1 вставлений рядок.
begin;
select id, quantity from subscription_items where id = 2 for update;
insert into seat_allocations (id, item_id, member_id, access_tier, allocated_by, allocated_at)
select 20500, i.id, 65, 'Basic', 2, '2026-06-15 10:00:00+00'
from subscription_items i
join plan_versions pv on pv.id = i.plan_version_id
where i.id = 2
  and (select count(*) from seat_allocations
       where item_id = 2 and access_tier = 'Basic' and released_at is null) < i.quantity * pv.basic_seats
returning id, item_id, member_id, access_tier;
rollback;

-- 3б. Місця нема: позиція 3 (1 Pro, уже зайнятий). Очікуємо 0 рядків.
begin;
select id, quantity from subscription_items where id = 3 for update;
insert into seat_allocations (id, item_id, member_id, access_tier, allocated_by, allocated_at)
select 20501, i.id, 65, 'Pro', 2, '2026-06-15 10:00:00+00'
from subscription_items i
join plan_versions pv on pv.id = i.plan_version_id
where i.id = 3
  and (select count(*) from seat_allocations
       where item_id = 3 and access_tier = 'Pro' and released_at is null) < i.quantity * pv.pro_seats
returning id, item_id, member_id, access_tier;
rollback;

-- 3в. Pro на Basic-позицію: у Basic pro_seats = 0, ємність Pro = 0. Очікуємо 0 рядків.
begin;
select id, quantity from subscription_items where id = 2 for update;
insert into seat_allocations (id, item_id, member_id, access_tier, allocated_by, allocated_at)
select 20502, i.id, 66, 'Pro', 2, '2026-06-15 10:00:00+00'
from subscription_items i
join plan_versions pv on pv.id = i.plan_version_id
where i.id = 2
  and (select count(*) from seat_allocations
       where item_id = 2 and access_tier = 'Pro' and released_at is null) < i.quantity * pv.pro_seats
returning id, item_id, member_id, access_tier;
rollback;
