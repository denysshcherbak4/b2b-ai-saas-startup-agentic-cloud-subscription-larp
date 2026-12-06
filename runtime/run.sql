-- Крок 1. Створює базу з нуля: таблиці, імпорт даних, обмеження, функції й тригер.
-- Запуск: docker compose exec -T db psql -U student -d b2b_final_project -f /runtime/run.sql
-- Скрипт видаляє схему public, тому стару базу перезапускати не треба.

\set ON_ERROR_STOP on
\pset pager off
SET TIME ZONE 'UTC';
SET DateStyle TO 'ISO, YMD';
SELECT current_database() AS database_name, current_user AS user_name;

SET client_min_messages = warning;
DROP SCHEMA IF EXISTS public CASCADE;
CREATE SCHEMA public;

\echo '== TABLES'
\ir ../schema/01_tables.sql
\echo '== LOAD'
\ir ../operations/load.sql
\echo '== CONSTRAINTS'
\ir ../schema/02_constraints.sql
\echo '== FUNCTIONS'
\ir ../schema/03_functions_membership.sql
\ir ../schema/04_trigger_hierarchy.sql
\ir ../schema/05_function_available_seats.sql
\ir ../schema/06_function_prorate.sql

\echo '== ROW COUNTS'
SELECT 'organisations' AS table_name, count(*) FROM organisations
UNION ALL SELECT 'users', count(*) FROM users
UNION ALL SELECT 'memberships', count(*) FROM memberships
UNION ALL SELECT 'plan_versions', count(*) FROM plan_versions
UNION ALL SELECT 'subscriptions', count(*) FROM subscriptions
UNION ALL SELECT 'subscription_periods', count(*) FROM subscription_periods
UNION ALL SELECT 'subscription_items', count(*) FROM subscription_items
UNION ALL SELECT 'seat_allocations', count(*) FROM seat_allocations
UNION ALL SELECT 'quantity_changes', count(*) FROM quantity_changes
UNION ALL SELECT 'change_members', count(*) FROM change_members
UNION ALL SELECT 'invoices', count(*) FROM invoices
UNION ALL SELECT 'invoice_items', count(*) FROM invoice_items;
