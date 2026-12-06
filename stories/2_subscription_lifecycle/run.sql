-- Роль 2. Підписки й версії тарифів (Олексій).
-- Проста історія: статистика сервісу за три місяці. Глибока: нова версія Basic зі збереженням погодженої ціни,
-- коригування рахунку, часткова й повна оплата, активація періоду, чернетка листа.
-- Запуск: docker compose exec -T db psql -U student -d b2b_final_project -f /stories/2_subscription_lifecycle/run.sql
-- Глибока історія працює в одній транзакції і в кінці відкочується, база не змінюється.

\set ON_ERROR_STOP off
\pset pager off
SET TIME ZONE 'UTC';

\echo '== 2. Проста історія: статистика за три місяці'
\ir simple_three_month_stats.sql

\echo '== 2. Глибока історія: нова версія тарифу'
\ir deep_price_version_renewal.sql
ROLLBACK;
