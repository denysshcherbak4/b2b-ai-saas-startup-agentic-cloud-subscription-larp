-- Негативний тест: Заборона перетину періодів членства одного користувача в одній компанії.

BEGIN;

INSERT INTO memberships (
    id, organisation_id, user_id,
    role, valid_from, valid_to
)
VALUES (
    15000, 1, 1, 'member',
    '2026-06-01 00:00:00+00', NULL
);

ROLLBACK;


--Позитивний тест: Дозвіл послідовних членств.

BEGIN;

--Завершення попереднього членства.
UPDATE memberships
SET valid_to = '2026-06-01 00:00:00+00'
WHERE id = 1;

--Створення нового членства без перетину періодів.
INSERT INTO memberships (
    id, organisation_id, user_id,
    role, valid_from, valid_to
)
VALUES (
    15000, 1, 1, 'member',
    '2026-06-01 00:00:00+00', NULL
);

--Перевірка збереження історії членства.
SELECT *
FROM memberships
WHERE user_id = 1
  AND organisation_id = 1
ORDER BY valid_from;

ROLLBACK;