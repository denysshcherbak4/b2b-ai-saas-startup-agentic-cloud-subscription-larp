-- for the base case

-- base case test (when 99)
-- expected: 99 seats, no discount, total 2970
with purchases as (
    select v.name, i.quantity, i.agreed_unit_price,
        i.quantity * i.agreed_unit_price as agreed_total,
        sum(i.quantity) over () as total_seats
    from subscription_items as i
    join subscription_periods as p on i.period_id = p.id
    join plan_versions as v on v.id = i.plan_version_id
    where p.buying_group_org_id = 1
        and p.starts_on = '2026-06-01' and not (i.id = 3)
)

select *,
	case
    when total_seats >= 100 then sum(agreed_total) over () * 0.90
    else sum(agreed_total) over ()
end as invoice_total
from purchases;

-- base case (total sum of the transaction in the invoice)
-- expected: 3 lines, total 2754
select invoices.document_no,
count(invoice_items.id) as lines_count,
sum(invoice_items.line_amount) as invoice_total
from invoices join invoice_items
on invoices.id = invoice_items.invoice_id
where invoices.id = 1
group by invoices.document_no;

-- complex case: rollback after an error
-- after operations+queries
-- select 1 / 0;
-- rollback;

-- expected: 2 rows before rollback
select *
from invoices
where id in (800001, 800002);
