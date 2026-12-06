-- Відновлення початкового стану після перенесення відділу.
-- Використовувати лише для демонстраційних даних.

BEGIN;

-- Видалення нових призначень ліцензій.
DELETE FROM seat_allocations
WHERE id BETWEEN 16000 AND 16011
  AND item_id = 2
  AND member_id BETWEEN 15000 AND 15011
  AND allocated_by = 2
  AND access_tier = 'Basic'
  AND allocated_at = '2026-06-15 12:00:00+00';

-- Видалення нових членств у дочірній компанії.
DELETE FROM memberships
WHERE id BETWEEN 15000 AND 15011
  AND organisation_id = 2
  AND user_id BETWEEN 4 AND 15
  AND role = 'member'
  AND valid_from = '2026-06-15 12:00:00+00';

-- Відновлення старих членств у головній компанії.
UPDATE memberships
SET valid_to = NULL
WHERE id BETWEEN 4 AND 15
  AND organisation_id = 1
  AND valid_to = '2026-06-15 12:00:00+00';

-- Відновлення попередніх призначень ліцензій.
UPDATE seat_allocations
SET released_at = NULL,
    released_by = NULL
WHERE id BETWEEN 1 AND 12
  AND member_id BETWEEN 4 AND 15
  AND item_id = 1
  AND access_tier = 'Basic'
  AND released_by = 1
  AND released_at = '2026-06-15 12:00:00+00';

COMMIT;

-- Перевірка відновлення початкового стану.
SELECT
    (SELECT COUNT(*)
     FROM memberships
     WHERE id BETWEEN 15000 AND 15011
       AND organisation_id = 2
       AND user_id BETWEEN 4 AND 15)
        AS new_memberships,

    (SELECT COUNT(*)
     FROM seat_allocations
     WHERE id BETWEEN 16000 AND 16011
       AND item_id = 2
       AND member_id BETWEEN 15000 AND 15011)
        AS new_allocations,

    available_seats(
        1, 'Basic', '2026-06-15 12:00:00+00'
    ) AS parent_free_basic,

    available_seats(
        2, 'Basic', '2026-06-15 12:00:00+00'
    ) AS child_free_basic;