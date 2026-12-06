-- Сесія A: перевіряємо відкат


BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT id FROM subscription_items WHERE id = 1301 FOR UPDATE;
UPDATE seat_allocations SET released_at = TIMESTAMPTZ '2026-06-15 14:05:00+00', released_by = 2
WHERE id IN (16000, 16001) AND item_id = 1301 AND released_at IS NULL
RETURNING id, member_id, access_tier;
SELECT 1/0;
ROLLBACK;
SELECT id, member_id, access_tier, released_at
FROM seat_allocations WHERE id IN (16000, 16001) ORDER BY id;