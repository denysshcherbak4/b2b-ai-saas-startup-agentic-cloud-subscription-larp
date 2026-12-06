-- Частина 4, кейс 7: список на пониження тарифу застарів.
-- У компанії 8 зайнятих Pro. На наступний період вона хоче 3 Pro і 5 Basic і вказала 5 працівників
-- для переходу на Basic. До дати зміни один із п'яти звільнився, а його Pro видали новому працівнику.
-- Правило: заявка застосовується лише якщо всі люди зі списку на дату зміни ще мають Pro.
-- Інакше після пониження лишилося б 4 зайнятих Pro при квоті 3. Чинна оплачена конфігурація діє далі.
-- Дані не змінюються (rollback).

-- Очікуємо: перша спроба застосувати змінює 0 рядків (у списку 5, з Pro лише 4), статус requested.
-- Адмін замінює звільненого на іншого працівника, друга спроба змінює 1 рядок, статус applied.
begin;

-- 1. Підготовка: org 2 має позицію з 8 Pro, зайняті працівниками 65-72
insert into subscription_items (id, source_item_id, period_id, plan_version_id, quantity, agreed_unit_price, effective_from, effective_to, status)
values (5501, null, 2, 2, 8, 90.00, '2026-06-01', '2026-07-01', 'active');

insert into seat_allocations (id, item_id, member_id, access_tier, allocated_by, allocated_at)
select 20400 + m.id, 5501, m.id, 'Pro', 2, '2026-06-01 09:00:00+00'
from memberships m
where m.organisation_id = 2 and m.id between 65 and 72;

-- 2. Заявка: з 01.07 перевести на Basic працівників 65-69 (5 людей)
insert into quantity_changes (id, operation_key, source_item_id, requested_by, quantity_moved, effective_on, status, requested_at)
values (5501, 'case7-downgrade-5', 5501, 2, 5, '2026-07-01', 'requested', '2026-06-10 10:00:00+00');
insert into change_members (change_id, member_id) values (5501, 65), (5501, 66), (5501, 67), (5501, 68), (5501, 69);

-- 3. Працівник 69 звільнився 25.06, його Pro отримав новий працівник 73
update seat_allocations set released_at = '2026-06-25 00:00:00+00', released_by = 2
where item_id = 5501 and member_id = 69 and released_at is null;
insert into seat_allocations (id, item_id, member_id, access_tier, allocated_by, allocated_at)
values (20473, 5501, 73, 'Pro', 2, '2026-06-25 00:00:00+00');

-- 4. Скільки людей зі списку ще мають Pro
select (select count(*) from change_members where change_id = 5501) as in_list,
       (select count(*) from change_members cm
        join seat_allocations sa on sa.member_id = cm.member_id
        where cm.change_id = 5501 and sa.item_id = 5501 and sa.released_at is null) as still_pro;

-- 5. Спроба застосувати: лише якщо всі зі списку ще на Pro. Очікуємо UPDATE 0.
update quantity_changes set status = 'applied', approved_by = 2, applied_at = '2026-07-01 00:00:00+00'
where id = 5501 and status = 'requested'
  and quantity_moved = (select count(*) from change_members cm
                        join seat_allocations sa on sa.member_id = cm.member_id
                        where cm.change_id = 5501 and sa.item_id = 5501 and sa.released_at is null);

select status as after_first_try from quantity_changes where id = 5501;

-- 6. Адмін замінює у списку звільненого 69 на працівника 70
delete from change_members where change_id = 5501 and member_id = 69;
insert into change_members (change_id, member_id) values (5501, 70);

-- 7. Друга спроба. Очікуємо UPDATE 1.
update quantity_changes set status = 'applied', approved_by = 2, applied_at = '2026-07-01 00:00:00+00'
where id = 5501 and status = 'requested'
  and quantity_moved = (select count(*) from change_members cm
                        join seat_allocations sa on sa.member_id = cm.member_id
                        where cm.change_id = 5501 and sa.item_id = 5501 and sa.released_at is null);

select status as after_second_try from quantity_changes where id = 5501;

rollback;
