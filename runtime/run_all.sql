-- Повний прогін: створює базу з нуля і по черзі запускає історії всіх п'яти ролей.
-- Запуск: docker compose exec -T db psql -U student -d b2b_final_project -f /runtime/run_all.sql > run_all.log
-- Кожна роль у кінці повертає базу до початкового стану, тому порядок ролей не важливий.

\ir run.sql
\ir ../stories/1_corporate_memberships/run.sql
\ir ../stories/2_subscription_lifecycle/run.sql
\ir ../stories/3_licence_allocation/run.sql
\ir ../stories/4_quantity_changes/run.sql
\ir ../stories/5_billing/run.sql
