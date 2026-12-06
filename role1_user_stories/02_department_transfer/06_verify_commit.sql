--Перевірка збереження результатів перенесення після успішного COMMIT.

SELECT
    (SELECT COUNT(*)
     FROM memberships
     WHERE id BETWEEN 15000 AND 15011)
        AS new_memberships,

    (SELECT COUNT(*)
     FROM seat_allocations
     WHERE id BETWEEN 16000 AND 16011)
        AS new_allocations,

    available_seats(
        1, 'Basic', '2026-06-15 12:00:00+00'
    ) AS parent_free_basic,

    available_seats(
        2, 'Basic', '2026-06-15 12:00:00+00'
    ) AS child_free_basic;
