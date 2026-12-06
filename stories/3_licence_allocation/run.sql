-- Роль 3. Призначення ліцензій і одночасні дії (Нікіта).
-- Проста історія: видача Pro з пакета. Глибока: обмін Basic і Pro за повних квот + друга сесія.
-- Запуск: docker compose exec -T db psql -U student -d b2b_final_project -f /stories/3_licence_allocation/run.sql
-- Тут сесії A і B виконуються по черзі. Щоб побачити очікування блокування наживо,
-- відкрийте два вікна pgAdmin і запускайте 03_session_a.sql та 04_session_b.sql паралельно (див. README.md).

\set ON_ERROR_STOP off
\pset pager off
SET TIME ZONE 'UTC';

\echo '== 3. Проста історія: видача Pro з пакета'
\ir simple_bundle_pro/01_prepare.sql
\ir simple_bundle_pro/02_assign_pro.sql
\ir simple_bundle_pro/03_check_full.sql
\ir simple_bundle_pro/04_finish.sql
\ir reset.sql

\echo '== 3. Глибока історія: обмін Basic і Pro'
\ir deep_basic_pro_swap/01_prepare.sql
\ir deep_basic_pro_swap/02_test_rollback.sql
\ir deep_basic_pro_swap/03_session_a.sql
\ir deep_basic_pro_swap/04_session_b.sql
\ir deep_basic_pro_swap/05_results.sql

\echo '== 3. Повернення до початкового стану'
\ir reset.sql
