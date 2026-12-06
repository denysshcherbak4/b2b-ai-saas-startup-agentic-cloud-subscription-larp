-- Роль 5. Рахунки та знижки (Денис).
-- Проста історія: спільний рахунок групи на 100 місць зі знижкою 10% (і перевірка 99 місць без знижки).
-- Глибока: окремі платники (70 і 40 місць) зі спільною знижкою на 110 місць, транзакція з відкатом.
-- Запуск: docker compose exec -T db psql -U student -d b2b_final_project -f /stories/5_billing/run.sql
-- Операція відкривається в 02 і перевіряється в 03 в тій самій сесії, потім відкочується.

\set ON_ERROR_STOP off
\pset pager off
SET TIME ZONE 'UTC';

\echo '== 5. Проста історія: спільний рахунок (100 і 99 місць)'
\ir 01_base_case_checks.sql

\echo '== 5. Глибока історія: окремі платники зі спільною знижкою'
\ir 02_separate_payers_operation.sql
\ir 03_separate_payers_tests.sql

\echo '== 5. Повторний рахунок: очікується помилка unique'
\ir 04_duplicate_invoice_test.sql

\echo '== 5. Відкат операції: тестових рахунків не лишилось'
ROLLBACK;
SELECT count(*) AS test_invoices_after_rollback FROM invoices WHERE id IN (800001, 800002);
