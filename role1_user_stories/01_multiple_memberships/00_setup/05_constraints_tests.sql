--Перевірка наявності обмежень цілісності даних.

SELECT table_name, constraint_name
FROM information_schema.table_constraints
WHERE constraint_name IN (
    'check_membership_role',
    'check_membership_dates',
    'check_no_self_parent'
);


--Тест 1: Заборона недопустимої ролі.

BEGIN;

UPDATE memberships
SET role = 'superadmin'
WHERE id = 1;

ROLLBACK;

--Тест 2: Заборона некоректного періоду членства.

BEGIN;

UPDATE memberships
SET valid_to = '2025-01-01'
WHERE id = 1;

ROLLBACK;

--Тест 3: Заборона посилання компанії на саму себе.

BEGIN;

UPDATE organisations
SET parent_id = 1
WHERE id = 1;

ROLLBACK;