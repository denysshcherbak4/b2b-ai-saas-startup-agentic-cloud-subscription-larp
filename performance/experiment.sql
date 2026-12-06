-- Експеримент з індексами: два важливі запити до й після індексу, однакові параметри.
-- Запуск (після runtime/run.sql): docker compose exec -T db psql -U student -d b2b_final_project -f /performance/experiment.sql
-- Усе виконується в транзакції й відкочується: база після експерименту без змін.
-- Другий індекс перевіряємо тут, але не залишаємо в indexes.sql.

\pset pager off
SET TIME ZONE 'UTC';
BEGIN;
ANALYZE;

\echo '== Обсяг даних'
SELECT
    (SELECT count(*) FROM seat_allocations) AS allocations_total,
    (SELECT count(*) FROM seat_allocations WHERE released_at IS NULL) AS allocations_active,
    (SELECT count(*) FROM subscription_periods) AS periods_total,
    (SELECT count(DISTINCT buying_group_org_id) FROM subscription_periods) AS buying_groups;

-- Запит 1. Скільки місць позиції зайнято зараз (перевірка квоти перед видачею місця).
-- Виконується при кожній видачі, обміні й переході (ролі 1, 3, 4). Параметри: позиція 1, Basic.
-- Запит 2. Закупівлі групи за період (основа розрахунку знижки, роль 5).
-- Параметри: група 1, період з 01.06.2026.

\echo '== ДО: запит 1'
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF)
SELECT count(*) FROM seat_allocations
WHERE item_id = 1 AND access_tier = 'Basic' AND released_at IS NULL;
SELECT count(*) AS q1_result FROM seat_allocations
WHERE item_id = 1 AND access_tier = 'Basic' AND released_at IS NULL;

\echo '== ДО: запит 2'
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF)
SELECT i.id, i.quantity, i.agreed_unit_price, p.payer_org_id
FROM subscription_items AS i
JOIN subscription_periods AS p ON i.period_id = p.id
WHERE p.buying_group_org_id = 1 AND p.starts_on = '2026-06-01';
SELECT count(*) AS q2_rows, sum(i.quantity * i.agreed_unit_price) AS q2_total
FROM subscription_items AS i
JOIN subscription_periods AS p ON i.period_id = p.id
WHERE p.buying_group_org_id = 1 AND p.starts_on = '2026-06-01';

\echo '== Створюємо індекси'
CREATE INDEX idx_allocations_active
ON seat_allocations (item_id, access_tier)
WHERE released_at IS NULL;

CREATE INDEX idx_periods_group_start
ON subscription_periods (buying_group_org_id, starts_on);

ANALYZE seat_allocations;
ANALYZE subscription_periods;

SELECT relname AS index_name, pg_size_pretty(pg_relation_size(oid)) AS index_size
FROM pg_class WHERE relname IN ('idx_allocations_active', 'idx_periods_group_start');

\echo '== ПІСЛЯ: запит 1'
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF)
SELECT count(*) FROM seat_allocations
WHERE item_id = 1 AND access_tier = 'Basic' AND released_at IS NULL;
SELECT count(*) AS q1_result FROM seat_allocations
WHERE item_id = 1 AND access_tier = 'Basic' AND released_at IS NULL;

\echo '== ПІСЛЯ: запит 2'
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF)
SELECT i.id, i.quantity, i.agreed_unit_price, p.payer_org_id
FROM subscription_items AS i
JOIN subscription_periods AS p ON i.period_id = p.id
WHERE p.buying_group_org_id = 1 AND p.starts_on = '2026-06-01';
SELECT count(*) AS q2_rows, sum(i.quantity * i.agreed_unit_price) AS q2_total
FROM subscription_items AS i
JOIN subscription_periods AS p ON i.period_id = p.id
WHERE p.buying_group_org_id = 1 AND p.starts_on = '2026-06-01';

ROLLBACK;
