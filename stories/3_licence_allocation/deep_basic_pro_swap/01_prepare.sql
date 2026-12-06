-- Сесія A: готуємо дані
SET TIME ZONE 'UTC';

BEGIN ISOLATION LEVEL READ COMMITTED;
INSERT INTO subscription_items
(id, period_id, plan_version_id, quantity, agreed_unit_price, effective_from, effective_to, status)
VALUES (1301, 2, 3, 1, 550, DATE '2026-06-01', DATE '2026-07-01', 'active');
-- Користувача 103 підвищують до адміністратора: старе членство (member) закривається 01.06,
-- нове (admin) починається з тієї ж дати, тож періоди не перетинаються (check_no_overlapping_memberships).
UPDATE memberships SET valid_to = TIMESTAMPTZ '2026-06-01 00:00:00+00'
WHERE id = 103 AND organisation_id = 2 AND user_id = 103 AND role = 'member' AND valid_to IS NULL;
INSERT INTO memberships (id, organisation_id, user_id, role, valid_from)
VALUES (14921, 2, 103, 'admin', TIMESTAMPTZ '2026-06-01 00:00:00+00');
INSERT INTO seat_allocations (id, item_id, member_id, access_tier, allocated_by, allocated_at)
SELECT 15935 + id, 1301, id, CASE WHEN id = 65 THEN 'Pro' ELSE 'Basic' END,
2, TIMESTAMPTZ '2026-06-15 14:00:00+00'
FROM memberships WHERE organisation_id = 2 AND id BETWEEN 65 AND 85;
COMMIT;