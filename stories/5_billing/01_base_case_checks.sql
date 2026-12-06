-- to look at the data (закоментовано: у повному прогоні виводить сотні рядків)
-- select * from subscription_items;
-- select * from plan_versions;
-- select * from subscription_periods;

-- base case (the parent company is buying 60 basic, 
-- the child company is buying 39 basic and 1 pro)
-- expected: 100 seats, 10% discount, total 2754
with purchases as (
    select v.name, i.quantity, i.agreed_unit_price,
        i.quantity * i.agreed_unit_price as agreed_total,
        sum(i.quantity) over () as total_seats
    from subscription_items as i
    join subscription_periods as p on i.period_id = p.id
    join plan_versions as v on v.id = i.plan_version_id
    where p.buying_group_org_id = 1
        and p.starts_on = '2026-06-01'
)

select *,
	case
    when total_seats >= 100 then sum(agreed_total) over () * 0.90
    else sum(agreed_total) over ()
end as invoice_total
from purchases;

-- complex case: invoices for separate payers (after running tests and operations)
-- expected: 110 seats, 10% discount, totals 1890 and 1080
select i.payer_org_id, ii.billed_quantity, ii.group_seats,
    ii.discount_rate, ii.line_amount
from invoices as i
join invoice_items as ii on i.id = ii.invoice_id
where i.id in (800001, 800002)
order by i.payer_org_id;

