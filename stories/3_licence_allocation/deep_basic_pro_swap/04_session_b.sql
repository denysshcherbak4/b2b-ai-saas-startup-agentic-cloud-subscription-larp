-- Сесія B: чекаємо, поки сесія A звільнить блокування
SET TIME ZONE 'UTC';
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT id FROM subscription_items WHERE id = 1301 FOR UPDATE;


-- Сесія B: перевіряємо старі призначення після обміну
UPDATE seat_allocations SET released_at = TIMESTAMPTZ '2026-06-15 14:06:00+00', released_by = 14921
WHERE id IN (16000, 16001) AND item_id = 1301 AND released_at IS NULL
AND EXISTS (SELECT 1 FROM seat_allocations WHERE id = 16000 AND member_id = 65 AND access_tier = 'Pro' AND released_at IS NULL)
AND EXISTS (SELECT 1 FROM seat_allocations WHERE id = 16001 AND member_id = 66 AND access_tier = 'Basic' AND released_at IS NULL)
RETURNING id, member_id, access_tier;
ROLLBACK;

