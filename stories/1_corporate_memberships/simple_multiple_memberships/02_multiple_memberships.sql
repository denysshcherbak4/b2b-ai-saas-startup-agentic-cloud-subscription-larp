--User Story 1: Членство користувача у двох компаніях.

BEGIN;

--Створення другого членства для наявного користувача.

INSERT INTO memberships(id, organisation_id, user_id, role, valid_from, valid_to)
VALUES (15000, 2, 1, 'member', '2026-06-01 00:00:00+00', NULL);

--Перегляд компаній та ролей користувача.

SELECT u.full_name, o.name, m.role
FROM users AS u
JOIN memberships AS m ON u.id = m.user_id
JOIN organisations AS o ON m.organisation_id = o.id
WHERE user_id = 1;

--Перевірка розмежування адміністративних прав.

SELECT
    is_active_member(1, 1, '2026-06-15 12:00:00+00')
        AS parent_membership,
    is_active_member(1, 2, '2026-06-15 12:00:00+00')
        AS child_membership,
    is_active_admin(1, 1, '2026-06-15 12:00:00+00')
        AS parent_admin,
    is_active_admin(1, 2, '2026-06-15 12:00:00+00')
        AS child_admin;

--Завершення членства в дочірній компанії.

UPDATE memberships
SET valid_to = '2026-09-01 00:00:00+00'
WHERE id = 15000;

--Перевірка початкового членства.

SELECT
    is_active_member(1, 2, '2026-05-01 00:00:00+00')
        AS before_membership,
    is_active_member(1, 2, '2026-08-01 00:00:00+00')
        AS during_membership,
    is_active_member(1, 2, '2026-09-01 00:00:00+00')
        AS at_membership_end,
    is_active_member(1, 2, '2026-10-01 00:00:00+00')
        AS after_membership,
    is_active_admin(1, 1, '2026-10-01 00:00:00+00')
        AS parent_admin;

ROLLBACK;

SELECT *
FROM memberships
WHERE id = 15000;