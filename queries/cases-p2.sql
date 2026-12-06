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


-- Кейс 2 — Перехід на нову версію тарифу зі збереженням погодженої ціни
-- Orion Group продовжує придбані місця Basic за старою ціною та докуповує місця за новою.
-- Звірка з договором виявляє помилку в рахунку, а історія партій пояснює клієнту зміну ціни.

-- Початковий стан
BEGIN;
SET LOCAL TIME ZONE 'UTC';

CREATE TEMP SEQUENCE renewal_id;

SELECT setval('renewal_id', greatest(
    (SELECT max(id) FROM plan_versions),
    (SELECT max(id) FROM subscription_periods),
    (SELECT max(id) FROM subscription_items),
    (SELECT max(id) FROM invoices),
    (SELECT max(id) FROM invoice_items)
));

CREATE TEMP TABLE selected_period (
    period_id int NOT NULL,
    current_basic_id int NOT NULL
);

INSERT INTO selected_period VALUES (
    (
        SELECT p.id
        FROM subscriptions s
        JOIN subscription_periods p ON p.subscription_id = s.id
        WHERE s.contract_code = 'CONTRACT-PARENT-001'
          AND p.starts_on = DATE '2026-06-01'
          AND p.activated_at IS NOT NULL
          AND NOT EXISTS (
              SELECT 1
              FROM subscription_periods booked
              WHERE booked.subscription_id = p.subscription_id
                AND booked.starts_on < p.ends_on + interval '2 months'
                AND booked.ends_on > p.ends_on
          )
          AND EXISTS (
              SELECT 1
              FROM subscription_items item
              JOIN plan_versions plan ON plan.id = item.plan_version_id
              WHERE item.period_id = p.id
                AND plan.plan_code = 'BASIC'
                AND item.effective_from < p.ends_on
                AND item.effective_to >= p.ends_on
          )
    ),
    (
        SELECT id
        FROM plan_versions
        WHERE plan_code = 'BASIC' AND on_sale_to IS NULL
    )
);

CREATE TEMP TABLE renewal AS
SELECT period.id AS original_period_id,
       period.subscription_id,
       period.payer_org_id,
       period.buying_group_org_id,
       period.ends_on AS renewal_date,
       selected.current_basic_id AS original_version_id,
       60 AS extra_seats,
       36.00 AS new_price,
       nextval('renewal_id')::int AS new_version_id,
       nextval('renewal_id')::int AS renewal_period_id,
       nextval('renewal_id')::int AS next_period_id,
       nextval('renewal_id')::int AS invoice_id,
       nextval('renewal_id')::int AS credit_id
FROM selected_period selected
JOIN subscription_periods period ON period.id = selected.period_id;

CREATE TEMP VIEW original_batches AS
SELECT item.*
FROM renewal r
JOIN subscription_items item ON item.period_id = r.original_period_id
WHERE item.effective_from < r.renewal_date
  AND item.effective_to >= r.renewal_date;

CREATE TEMP VIEW contract_overview AS
SELECT recipient.name AS "Компанія",
       payer.name AS "Платник",
       contract.contract_code AS "Договір",
       period.starts_on AS "Початок періоду",
       period.status AS "Статус",
       period.activated_at AS "Активовано",
       sum(item.quantity * plan.basic_seats) AS "Basic",
       string_agg(
           format('%s v%s: %s × %s', plan.name, plan.version_no,
                  item.quantity, round(item.agreed_unit_price, 2)),
           ' + ' ORDER BY item.id
       ) AS "Склад покупки",
       round(sum(item.quantity * item.agreed_unit_price), 2) AS "Сума до знижки"
FROM renewal
JOIN subscriptions contract ON contract.id = renewal.subscription_id
JOIN organisations recipient ON recipient.id = contract.recipient_org_id
JOIN subscription_periods period ON period.subscription_id = contract.id
JOIN organisations payer ON payer.id = period.payer_org_id
JOIN subscription_items item ON item.period_id = period.id
JOIN plan_versions plan ON plan.id = item.plan_version_id
GROUP BY recipient.name, payer.name, contract.contract_code, period.id;

SELECT * FROM contract_overview ORDER BY "Початок періоду";


-- Оновлення тарифу
UPDATE plan_versions plan
SET on_sale_to = renewal.renewal_date - 1
FROM renewal
WHERE plan.id = renewal.original_version_id;

INSERT INTO plan_versions (
    id, plan_code, name, kind, basic_seats, pro_seats,
    version_no, list_price, terms, on_sale_from
)
SELECT r.new_version_id, plan.plan_code, plan.name, plan.kind,
       plan.basic_seats, plan.pro_seats, plan.version_no + 1,
       r.new_price, plan.terms, r.renewal_date
FROM renewal r
JOIN plan_versions plan ON plan.id = r.original_version_id;

SELECT plan.name AS "Тариф",
       plan.version_no AS "Версія",
       plan.list_price AS "Ціна в каталозі",
       plan.on_sale_from AS "Продаж з",
       plan.on_sale_to AS "Продаж до",
       coalesce(sum(item.quantity), 0) AS "Місць у початковій покупці",
       item.agreed_unit_price AS "Ціна за договором"
FROM renewal r
JOIN plan_versions plan ON plan.id IN (r.original_version_id, r.new_version_id)
LEFT JOIN original_batches item ON item.plan_version_id = plan.id
GROUP BY plan.id, item.agreed_unit_price
ORDER BY plan.version_no, item.agreed_unit_price;


-- Продовження підписки
INSERT INTO subscription_periods (
    id, subscription_id, payer_org_id, buying_group_org_id,
    starts_on, ends_on, status
)
SELECT dates.id, r.subscription_id, r.payer_org_id, r.buying_group_org_id,
       dates.starts_on, dates.ends_on, 'pending'
FROM renewal r
CROSS JOIN LATERAL (VALUES
    (r.renewal_period_id,
     r.renewal_date,
     (r.renewal_date + interval '1 month')::date),
    (r.next_period_id,
     (r.renewal_date + interval '1 month')::date,
     (r.renewal_date + interval '2 months')::date)
) dates(id, starts_on, ends_on);

INSERT INTO subscription_items (
    id, source_item_id, period_id, plan_version_id, quantity,
    agreed_unit_price, effective_from, effective_to, status
)
SELECT nextval('renewal_id'), item.id, p.id, item.plan_version_id, item.quantity,
       item.agreed_unit_price, p.starts_on, p.ends_on, 'pending'
FROM original_batches item
CROSS JOIN renewal r
JOIN subscription_periods p ON p.id = r.renewal_period_id

UNION ALL

SELECT nextval('renewal_id'), NULL, p.id, r.new_version_id, r.extra_seats,
       r.new_price, p.starts_on, p.ends_on, 'pending'
FROM renewal r
JOIN subscription_periods p ON p.id = r.renewal_period_id;

INSERT INTO subscription_items (
    id, source_item_id, period_id, plan_version_id, quantity,
    agreed_unit_price, effective_from, effective_to, status
)
SELECT nextval('renewal_id'), item.id, period.id,
       CASE WHEN plan.plan_code = 'BASIC' THEN r.new_version_id ELSE plan.id END,
       item.quantity,
       CASE WHEN plan.plan_code = 'BASIC' THEN r.new_price ELSE item.agreed_unit_price END,
       period.starts_on, period.ends_on, 'pending'
FROM renewal r
JOIN subscription_items item ON item.period_id = r.renewal_period_id
JOIN subscription_periods period ON period.id = r.next_period_id
JOIN plan_versions plan ON plan.id = item.plan_version_id;

SELECT * FROM contract_overview ORDER BY "Початок періоду";


-- Коригування рахунку
INSERT INTO invoices (
    id, payer_org_id, document_no, kind,
    billing_start, billing_end, issued_at, status
)
SELECT doc.id, r.payer_org_id, doc.number, doc.kind,
       period.starts_on, period.ends_on, doc.issued_on, 'issued'
FROM renewal r
JOIN subscription_periods period ON period.id = r.renewal_period_id
CROSS JOIN LATERAL (VALUES
    (r.invoice_id, 'DEMO-ORION-INV', 'invoice', r.renewal_date),
    (r.credit_id,  'DEMO-ORION-ADJ', 'credit',  r.renewal_date + 1)
) doc(id, number, kind, issued_on);

WITH group_size AS (
    SELECT sum(item.quantity * (plan.basic_seats + plan.pro_seats))::int AS seats
    FROM renewal r
    JOIN subscription_periods period
      ON period.buying_group_org_id = r.buying_group_org_id
     AND period.starts_on <= r.renewal_date
     AND r.renewal_date < period.ends_on
     AND (
         period.id = r.renewal_period_id
         OR (
             period.activated_at <= r.renewal_date::timestamptz
             AND period.status IN ('active', 'ended')
         )
     )
    JOIN subscription_items item
      ON item.period_id = period.id
     AND item.effective_from <= r.renewal_date
     AND r.renewal_date < item.effective_to
    JOIN plan_versions plan ON plan.id = item.plan_version_id
),
discount AS (
    SELECT seats, CASE WHEN seats >= 100 THEN 0.10 ELSE 0 END AS rate
    FROM group_size
)
INSERT INTO invoice_items (
    id, invoice_id, item_id, service_from, service_to, billed_quantity,
    unit_price, group_seats, discount_rate, line_amount
)
SELECT nextval('renewal_id'), r.invoice_id, item.id,
       item.effective_from, item.effective_to, item.quantity,
       price.unit_price, discount.seats, discount.rate,
       round(item.quantity * price.unit_price * (1 - discount.rate), 2)
FROM renewal r
JOIN subscription_items item ON item.period_id = r.renewal_period_id
JOIN plan_versions plan ON plan.id = item.plan_version_id
CROSS JOIN LATERAL (
    SELECT CASE WHEN plan.plan_code = 'BASIC' THEN r.new_price
                ELSE item.agreed_unit_price END AS unit_price
) price
CROSS JOIN discount;

SELECT invoice.document_no AS "Рахунок",
       CASE WHEN item.source_item_id IS NULL
            THEN 'Докуплена' ELSE 'Продовжена' END AS "Партія",
       line.billed_quantity AS "Місць",
       item.agreed_unit_price AS "Ціна договору",
       line.unit_price AS "Виставлена ціна",
       line.line_amount AS "Виставлено зі знижкою"
FROM renewal r
JOIN invoices invoice ON invoice.id = r.invoice_id
JOIN invoice_items line ON line.invoice_id = invoice.id
JOIN subscription_items item ON item.id = line.item_id
ORDER BY item.source_item_id NULLS LAST, line.id;


-- Коригування позицій
INSERT INTO invoice_items (
    id, original_line_id, invoice_id, item_id, service_from, service_to,
    billed_quantity, unit_price, group_seats, discount_rate, line_amount
)
SELECT nextval('renewal_id'), line.id, r.credit_id, item.id,
       line.service_from, line.service_to, line.billed_quantity,
       item.agreed_unit_price - line.unit_price,
       line.group_seats, line.discount_rate,
       round(line.billed_quantity * item.agreed_unit_price * (1 - line.discount_rate), 2)
           - line.line_amount
FROM renewal r
JOIN invoice_items line ON line.invoice_id = r.invoice_id
JOIN subscription_items item ON item.id = line.item_id
WHERE line.unit_price > item.agreed_unit_price
  AND NOT EXISTS (
      SELECT 1
      FROM invoice_items existing
      WHERE existing.invoice_id = r.credit_id
        AND existing.original_line_id = line.id
  );

SELECT credit.document_no AS "Документ",
       original.id AS "Рядок рахунку",
       original.billed_quantity AS "Місць",
       original.unit_price AS "Було за місце",
       item.agreed_unit_price AS "Погоджено за місце",
       original.line_amount AS "До коригування",
       correction.line_amount AS "Коригування",
       original.line_amount + correction.line_amount AS "Після коригування"
FROM renewal r
JOIN invoices credit ON credit.id = r.credit_id
JOIN invoice_items correction ON correction.invoice_id = credit.id
JOIN invoice_items original ON original.id = correction.original_line_id
                           AND original.invoice_id = r.invoice_id
JOIN subscription_items item ON item.id = original.item_id
ORDER BY original.id;


-- Звірка сум
CREATE TEMP VIEW invoice_breakdown AS
SELECT line.service_from, line.service_to, line.item_id,
       line.billed_quantity, line.unit_price, line.discount_rate,
       line.line_amount AS billed,
       coalesce(
           sum(credit.line_amount) FILTER (WHERE document.id IS NOT NULL), 0
       ) AS adjustment
FROM renewal r
JOIN invoice_items line ON line.invoice_id = r.invoice_id
LEFT JOIN invoice_items credit ON credit.original_line_id = line.id
LEFT JOIN invoices document ON document.id = credit.invoice_id
                           AND document.status IN ('issued', 'paid')
GROUP BY line.id;

CREATE TEMP VIEW invoice_total AS
SELECT sum(billed) AS billed,
       sum(adjustment) AS adjustment,
       sum(billed + adjustment) AS payable
FROM invoice_breakdown;

WITH batches AS (
    SELECT CASE WHEN item.source_item_id IS NULL
                THEN 'Докуплена партія' ELSE 'Продовжена партія'
           END AS batch,
           item.agreed_unit_price,
           line.*
    FROM invoice_breakdown line
    JOIN subscription_items item ON item.id = line.item_id
)
SELECT coalesce(batch, 'Разом') AS "Партія",
       sum(billed_quantity) AS "Місць",
       CASE WHEN grouping(batch) = 0
            THEN max(agreed_unit_price) END AS "Ціна договору",
       CASE WHEN grouping(batch) = 0
            THEN max(unit_price) END AS "Виставлена ціна",
       sum(billed) AS "Виставлено зі знижкою",
       sum(adjustment) AS "Коригування",
       sum(billed + adjustment) AS "До оплати"
FROM batches
GROUP BY GROUPING SETS ((batch), ())
ORDER BY grouping(batch), batch;

-- Підтвердження оплати
CREATE TEMP TABLE receipts (
    reference text PRIMARY KEY,
    invoice_id int NOT NULL,
    amount numeric(14,2) NOT NULL CHECK (amount > 0),
    confirmed_at timestamptz NOT NULL
);

CREATE TEMP VIEW payment_overview AS
SELECT org.name AS "Компанія",
       contract.contract_code AS "Договір",
       invoice.document_no AS "Рахунок",
       total.payable AS "До оплати",
       coalesce(paid.amount, 0) AS "Зараховано",
       greatest(total.payable - coalesce(paid.amount, 0), 0) AS "Залишок",
       greatest(coalesce(paid.amount, 0) - total.payable, 0) AS "Переплата",
       invoice.status AS "Статус рахунку",
       period.status AS "Статус періоду",
       period.activated_at AS "Активовано"
FROM renewal r
JOIN invoices invoice ON invoice.id = r.invoice_id
JOIN subscription_periods period ON period.id = r.renewal_period_id
JOIN subscriptions contract ON contract.id = period.subscription_id
JOIN organisations org ON org.id = contract.recipient_org_id
CROSS JOIN invoice_total total
LEFT JOIN (
    SELECT invoice_id, sum(amount) AS amount
    FROM receipts
    GROUP BY invoice_id
) paid ON paid.invoice_id = invoice.id;
CREATE TEMP VIEW incoming_receipts AS
SELECT receipt.*
FROM receipts receipt
WHERE receipt.confirmed_at >= (
    SELECT greatest(credit.issued_at, (
        SELECT max(previous.confirmed_at)
        FROM receipts previous
        WHERE previous.invoice_id = receipt.invoice_id
    ))
    FROM renewal r
    JOIN invoices credit ON credit.id = r.credit_id
    WHERE r.invoice_id = receipt.invoice_id
)
WITH CHECK OPTION;

CREATE TEMP VIEW billing_mismatches AS
WITH purchases AS (
    SELECT item.id, item.quantity, item.effective_from, item.effective_to
    FROM renewal r
    JOIN subscription_items item ON item.period_id = r.renewal_period_id
),
charges AS (
    SELECT line.item_id, line.service_from, line.service_to,
           sum(line.billed_quantity) AS quantity,
           sum(line.billed + line.adjustment) AS charged,
           sum(round(line.billed_quantity * item.agreed_unit_price
                     * (1 - line.discount_rate), 2)) AS agreed
    FROM invoice_breakdown line
    JOIN subscription_items item ON item.id = line.item_id
    GROUP BY line.item_id, line.service_from, line.service_to
)
SELECT coalesce(p.id, c.item_id) AS item_id
FROM purchases p
FULL JOIN charges c ON c.item_id = p.id
                   AND c.service_from = p.effective_from
                   AND c.service_to = p.effective_to
WHERE p.quantity IS DISTINCT FROM c.quantity
   OR c.charged IS DISTINCT FROM c.agreed;

CREATE FUNCTION pg_temp.record_payment(
    doc_no text,
    ref text,
    paid_amount numeric,
    confirmed timestamptz
)
RETURNS numeric
LANGUAGE SQL
BEGIN ATOMIC
    INSERT INTO incoming_receipts (reference, invoice_id, amount, confirmed_at)
    SELECT ref, (
        SELECT invoice.id
        FROM renewal r
        JOIN invoices invoice ON invoice.id = r.invoice_id
        WHERE invoice.document_no = doc_no
    ), paid_amount, confirmed
    EXCEPT
    SELECT reference, invoice_id, amount, confirmed_at
    FROM receipts
    WHERE reference = ref;

    UPDATE invoices invoice
    SET status = 'paid', paid_at = confirmed, payment_ref = ref
    FROM renewal r, invoice_total total
    WHERE invoice.id = r.invoice_id
      AND invoice.status = 'issued'
      AND total.payable <= (
          SELECT sum(amount)
          FROM receipts
          WHERE invoice_id = invoice.id
      );

    UPDATE subscription_periods period
    SET status = 'active',
        activated_at = greatest(invoice.paid_at, period.starts_on::timestamptz)
    FROM renewal r
    JOIN invoices invoice ON invoice.id = r.invoice_id
    WHERE period.id = r.renewal_period_id
      AND period.status = 'pending'
      AND invoice.status = 'paid'
      AND NOT EXISTS (SELECT 1 FROM billing_mismatches);

    UPDATE subscription_items item
    SET status = 'active'
    FROM renewal r
    JOIN subscription_periods period ON period.id = r.renewal_period_id
    WHERE item.period_id = period.id
      AND item.status = 'pending'
      AND period.status = 'active';

    SELECT "Залишок" FROM payment_overview;
END;
SELECT * FROM payment_overview;

-- Часткова оплата
SELECT pg_temp.record_payment(
    'DEMO-ORION-INV', 'ORION-PAY-1', 3000, '2026-07-03 09:00+00'
);
SELECT * FROM payment_overview;


-- Остаточна оплата
SELECT pg_temp.record_payment(
    'DEMO-ORION-INV', 'ORION-PAY-2', 564, '2026-07-03 10:15+00'
);
SELECT * FROM payment_overview;

-- Історія партій
WITH RECURSIVE history AS (
    SELECT item.id AS latest_id,
           item.id, item.source_item_id, item.period_id, item.plan_version_id,
           item.quantity, item.agreed_unit_price, 0 AS depth
    FROM renewal r
    JOIN subscription_items item ON item.period_id = r.next_period_id

    UNION ALL

    SELECT history.latest_id,
           parent.id, parent.source_item_id, parent.period_id, parent.plan_version_id,
           parent.quantity, parent.agreed_unit_price, history.depth + 1
    FROM history
    JOIN subscription_items parent ON parent.id = history.source_item_id
    JOIN subscription_periods child_period ON child_period.id = history.period_id
    JOIN subscription_periods parent_period ON parent_period.id = parent.period_id
      AND parent_period.subscription_id = child_period.subscription_id
      AND parent_period.starts_on < child_period.starts_on
)
SELECT org.name AS "Компанія",
       contract.contract_code AS "Договір",
       CASE WHEN min(period.starts_on) < r.renewal_date
            THEN 'Продовжена партія' ELSE 'Докуплена партія' END AS "Партія",
       max(history.quantity) FILTER (WHERE depth = 0) AS "Місць",
       string_agg(
           format('%s · v%s · %s', to_char(period.starts_on, 'MM.YYYY'),
                  plan.version_no, round(history.agreed_unit_price, 2)),
           ' → ' ORDER BY depth DESC
       ) AS "Історія ціни"
FROM history
JOIN subscription_periods period ON period.id = history.period_id
JOIN plan_versions plan ON plan.id = history.plan_version_id
JOIN renewal r ON r.subscription_id = period.subscription_id
JOIN subscriptions contract ON contract.id = r.subscription_id
JOIN organisations org ON org.id = contract.recipient_org_id
GROUP BY org.name, contract.contract_code, history.latest_id, r.renewal_date
ORDER BY min(period.starts_on), history.latest_id;


-- Чернетка листа
SELECT DISTINCT
       contact.email AS email_to,
       format('Умови підписки за %s · %s',
              to_char(period.starts_on, 'MM.YYYY'), contract.contract_code) AS subject,
       concat_ws(E'\n\n',
           'Добрий день, [ім’я отримувача]!',
           format('Для %s за договором %s у періоді %s погоджено: %s.',
                  overview."Компанія", contract.contract_code,
                  to_char(period.starts_on, 'MM.YYYY'), overview."Склад покупки"),
           format('Рахунок %s. Початкова сума: %s. Коригування: %s. Підсумкова сума: %s.',
                  invoice.document_no, round(total.billed, 2),
                  round(total.adjustment, 2), round(total.payable, 2)),
           CASE
               WHEN invoice.status <> 'paid' THEN
                   'Доступ очікує підтвердження повної оплати.'
               WHEN period.activated_at IS NULL THEN
                   'Оплату підтверджено. Активація очікує звірки позицій.'
               ELSE format('Оплату підтверджено. Доступ активовано %s UTC.',
                           to_char(period.activated_at AT TIME ZONE 'UTC',
                                   'DD.MM.YYYY HH24:MI'))
           END,
           format('Умови на %s: [вкажіть ціну й кількість місць].',
                  to_char(period.ends_on, 'MM.YYYY')),
           '[Коментар менеджера]',
           '[Підпис]'
       ) AS draft_body
FROM renewal r
JOIN subscription_periods period ON period.id = r.renewal_period_id
JOIN subscriptions contract ON contract.id = r.subscription_id
JOIN invoices invoice ON invoice.id = r.invoice_id
JOIN invoices credit ON credit.id = r.credit_id
JOIN contract_overview overview ON overview."Договір" = contract.contract_code
                              AND overview."Початок періоду" = period.starts_on
JOIN memberships admin ON admin.organisation_id = contract.recipient_org_id
                      AND admin.role = 'admin'
JOIN users contact ON contact.id = admin.user_id
CROSS JOIN invoice_total total
WHERE admin.valid_from <= coalesce(invoice.paid_at, credit.issued_at)
  AND (admin.valid_to IS NULL
       OR admin.valid_to > coalesce(invoice.paid_at, credit.issued_at));
