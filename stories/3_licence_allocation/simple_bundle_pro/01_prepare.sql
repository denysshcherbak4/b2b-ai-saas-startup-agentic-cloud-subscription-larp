-- Готуємо дані:
SET TIME ZONE 'UTC';
BEGIN ISOLATION LEVEL READ COMMITTED;

INSERT INTO subscription_items
(id, period_id, plan_version_id, quantity, agreed_unit_price, effective_from, effective_to, status)
VALUES (1301, 2, 3, 1, 550, DATE '2026-06-01', DATE '2026-07-01', 'active');

SELECT id FROM subscription_items WHERE id = 1301 FOR UPDATE;

