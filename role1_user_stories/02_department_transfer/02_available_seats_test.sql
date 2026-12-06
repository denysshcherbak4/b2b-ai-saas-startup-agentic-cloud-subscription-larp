--Перевірка кількості вільних ліцензій до перенесення відділу.

SELECT
    available_seats(
        1, 'Basic', '2026-06-15 12:00:00+00'
    ) AS parent_basic,
    available_seats(
        2, 'Basic', '2026-06-15 12:00:00+00'
    ) AS child_basic,
    available_seats(
        3, 'Pro', '2026-06-15 12:00:00+00'
    ) AS child_pro;