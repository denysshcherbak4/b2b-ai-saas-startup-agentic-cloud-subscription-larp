-- Роль 4. Зміни кількості й переходи між тарифами (Тарас).
-- Проста історія: перехід 3 працівників з Basic на Pro посеред місяця (кейс 5).
-- Глибока: застарілий список на пониження тарифу (кейс 7). Додатково: кейси 6 і 8.
-- Запуск: docker compose exec -T db psql -U student -d b2b_final_project -f /stories/4_quantity_changes/run.sql
-- Кожен блок закінчується rollback, база не змінюється. Очікувані помилки показані у виводі.

\set ON_ERROR_STOP off
\pset pager off
SET TIME ZONE 'UTC';

\echo '== 4. Перевірки обмежень'
\ir checks_constraints.sql

\echo '== 4. Проста історія: перехід частини команди на Pro'
\ir simple_upgrade_part_of_team/01_upgrade_basic_to_pro.sql

\echo '== 4. Глибока історія: застарілий список на пониження'
\ir deep_stale_downgrade_list/01_stale_downgrade_list.sql

\echo '== 4. Додатково: зміна прайсу посеред місяця, повторна оплата'
\ir extra/01_price_change_mid_month.sql
\ir extra/02_duplicate_payment.sql

\echo '== 4. Бізнес-запит'
\ir queries.sql
