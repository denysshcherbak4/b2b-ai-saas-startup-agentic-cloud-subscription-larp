--Негативний тест: Заборона циклу в корпоративній ієрархії.

BEGIN;

UPDATE organisations
SET parent_id = 2
WHERE id = 1;

ROLLBACK;

--Позитивний тест: Дозвіл коректної зміни ієрархії.

BEGIN;

UPDATE organisations
SET parent_id = NULL
WHERE id = 2;

SELECT id, name, parent_id
FROM organisations
WHERE id IN (1, 2);

ROLLBACK;