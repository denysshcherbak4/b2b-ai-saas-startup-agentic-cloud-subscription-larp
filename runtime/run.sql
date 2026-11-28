\set ON_ERROR_STOP on
\pset pager off
SET TIME ZONE 'UTC';
SET DateStyle TO 'ISO, YMD';
SELECT current_database() AS database_name, current_user AS user_name;
\echo SCHEMA
\i /schema/schema.sql
\echo LOAD
\i /operations/load.sql
