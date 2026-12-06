--Перевірка функції визначення чинного членства.

SELECT
    is_active_member(1, 1, '2026-06-15 12:00:00+00') AS test_valid,
    is_active_member(1, 2, '2026-06-15 12:00:00+00') AS test_wrong_company,
    is_active_member(4, 1, '2026-06-15 12:00:00+00') AS test_employee,
    is_active_member(1, 1, '2025-01-01 00:00:00+00') AS test_before_start;

--Перевірка функції визначення адміністративних прав.

SELECT
    is_active_admin(1, 1, '2026-06-15 12:00:00+00') AS test_parent_admin,
    is_active_admin(1, 2, '2026-06-15 12:00:00+00') AS test_wrong_company,
    is_active_admin(2, 2, '2026-06-15 12:00:00+00') AS test_child_admin,
    is_active_admin(4, 1, '2026-06-15 12:00:00+00') AS test_employee,
    is_active_admin(1, 1, '2025-01-01 00:00:00+00') AS test_before_start;
