-- Прибираємо тестові дані обох кейсів
BEGIN ISOLATION LEVEL READ COMMITTED;

DELETE FROM seat_allocations
WHERE (item_id = 1301 AND id BETWEEN 16000 AND 16023)
OR (item_id = 900001 AND id BETWEEN 900065 AND 900092);

DELETE FROM subscription_items
WHERE id IN (1301, 900001) AND period_id = 2 AND plan_version_id = 3;

DELETE FROM memberships
WHERE id IN (14921, 900050) AND organisation_id = 2 AND user_id = 103
AND role = 'admin' AND valid_from = TIMESTAMPTZ '2026-06-01 00:00:00+00'
AND valid_to IS NULL;

-- Повертаємо користувачу 103 початкове членство (member без дати завершення).
UPDATE memberships SET valid_to = NULL
WHERE id = 103 AND organisation_id = 2 AND user_id = 103 AND role = 'member'
AND valid_to = TIMESTAMPTZ '2026-06-01 00:00:00+00';

COMMIT;

SELECT (SELECT COUNT(*) FROM subscription_items WHERE id IN (1301, 900001)) AS test_items,
(SELECT COUNT(*) FROM seat_allocations WHERE item_id IN (1301, 900001)) AS test_allocations,
(SELECT COUNT(*) FROM memberships WHERE id IN (14921, 900050)) AS test_admins;
