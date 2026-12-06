-- Роль 1. Компанії та членство (Федір).
-- Проста історія: працівник у двох компаніях. Глибока: перенесення відділу (commit і rollback).
-- Запуск: docker compose exec -T db psql -U student -d b2b_final_project -f /stories/1_corporate_memberships/run.sql
-- Очікувані помилки (порушення обмежень) показані в виводі; база в кінці повертається до початкового стану (reset.sql).

\set ON_ERROR_STOP off
\pset pager off
SET TIME ZONE 'UTC';

\echo '== 1. Перевірки обмежень і ієрархії'
\ir checks/01_constraints_tests.sql
\ir checks/02_hierarchy_tests.sql

\echo '== 1. Проста історія: членство в кількох компаніях'
\ir simple_multiple_memberships/01_permissions_tests.sql
\ir simple_multiple_memberships/02_multiple_memberships.sql
\ir simple_multiple_memberships/03_membership_periods_tests.sql

\echo '== 1. Глибока історія: перенесення відділу'
\ir deep_department_transfer/01_available_seats_before.sql
\ir deep_department_transfer/02_transfer_rollback.sql
\ir deep_department_transfer/03_insufficient_seats_test.sql
\ir deep_department_transfer/04_unauthorised_transfer_test.sql
\ir deep_department_transfer/05_transfer_commit.sql
\ir deep_department_transfer/06_verify_commit.sql

\echo '== 1. Бізнес-запити (після перенесення)'
\ir queries.sql

\echo '== 1. Повернення до початкового стану'
\ir reset.sql
