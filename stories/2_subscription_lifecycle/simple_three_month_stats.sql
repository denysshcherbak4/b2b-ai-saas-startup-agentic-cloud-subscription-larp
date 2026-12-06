-- Кейс 1 — Статистика сервісу підписок за три місяці
-- Компанія порівнює кількість договорів, місць Basic і Pro та погоджену вартість підписок.
-- Перші періоди й продовження обліковуються окремо, щоб бачити, за рахунок чого змінюються показники сервісу.

WITH settings AS (
    SELECT DATE '2026-06-01' AS last_month
),
months AS (
    SELECT month_start::date AS month_start,
           (month_start + interval '1 month')::date AS next_month
    FROM settings
    CROSS JOIN generate_series(
        last_month::timestamp - interval '3 months',
        last_month::timestamp,
        interval '1 month'
    ) AS calendar(month_start)
),
activated_periods AS (
    SELECT period.*, min(starts_on) OVER (PARTITION BY subscription_id) AS first_start
    FROM subscription_periods period
    WHERE activated_at IS NOT NULL
),
period_starts AS (
    SELECT month_start,
           count(DISTINCT period.subscription_id) FILTER (
               WHERE period.starts_on = period.first_start
           ) AS first_periods,
           count(DISTINCT period.subscription_id) FILTER (
               WHERE EXISTS (
                   SELECT 1
                   FROM activated_periods previous
                   WHERE previous.subscription_id = period.subscription_id
                     AND previous.ends_on = period.starts_on
               )
           ) AS renewals
    FROM months
    JOIN activated_periods period
      ON period.starts_on >= month_start
     AND period.starts_on < next_month
     AND period.activated_at < (next_month::timestamp AT TIME ZONE 'UTC')
    GROUP BY month_start
),
month_end_totals AS (
    SELECT month_start,
           count(DISTINCT period.subscription_id) AS contracts,
           coalesce(sum(item.quantity * plan.basic_seats), 0) AS basic,
           coalesce(sum(item.quantity * plan.pro_seats), 0) AS pro,
           coalesce(sum(item.quantity * item.agreed_unit_price), 0) AS amount
    FROM months
    LEFT JOIN activated_periods period
      ON period.starts_on < next_month AND period.ends_on >= next_month
     AND period.activated_at < (next_month::timestamp AT TIME ZONE 'UTC')
    LEFT JOIN subscription_items item
      ON item.period_id = period.id
     AND item.effective_from < next_month AND item.effective_to >= next_month
    LEFT JOIN plan_versions plan ON plan.id = item.plan_version_id
    GROUP BY month_start
),
monthly_report AS (
    SELECT month_end_totals.*,
           lag(amount) OVER (ORDER BY month_start) AS previous_amount
    FROM month_end_totals
)
SELECT to_char(month_start, 'MM.YYYY') AS "Місяць",
       contracts AS "Договори",
       coalesce(first_periods, 0) AS "Перші періоди",
       coalesce(renewals, 0) AS "Продовжені",
       basic AS "Basic",
       pro AS "Pro",
       basic + pro AS "Усі місця",
       amount AS "Вартість",
       amount - previous_amount AS "Зміна вартості",
       round(100 * (amount - previous_amount) / nullif(previous_amount, 0), 2) AS "Зміна, %",
       round(amount / nullif(contracts, 0), 2) AS "Середня на договір"
FROM monthly_report
LEFT JOIN period_starts USING (month_start)
WHERE previous_amount IS NOT NULL
ORDER BY month_start;

