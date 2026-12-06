-- Повний прогін: перед кожною роллю база створюється з нуля (run.sql),
-- тож тестові дані однієї ролі не впливають на іншу (наприклад, id 16000 у ролей 1 і 3).
-- Запуск: docker compose exec -T db psql -U student -d b2b_final_project -f /runtime/run_all.sql > run_all.log

\ir run.sql
\ir ../stories/1_corporate_memberships/run.sql
\ir run.sql
\ir ../stories/2_subscription_lifecycle/run.sql
\ir run.sql
\ir ../stories/3_licence_allocation/run.sql
\ir run.sql
\ir ../stories/4_quantity_changes/run.sql
\ir run.sql
\ir ../stories/5_billing/run.sql
