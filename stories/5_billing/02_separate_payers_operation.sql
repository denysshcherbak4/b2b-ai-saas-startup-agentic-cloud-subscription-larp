-- for the complicated case
-- contracts for the parent and child companies
select id, recipient_org_id, contract_code
from subscriptions
where recipient_org_id in (1, 2);

-- checking if there is such id (before)
select id
from subscription_periods
where id in (800001, 800002);

-- complex case: separate payers, shared discount (additional data for a test)
-- in subscription_periods
begin isolation level read committed;
insert into subscription_periods (id, subscription_id, payer_org_id,
buying_group_org_id, starts_on, ends_on, status)
values
    (800001, 1, 1, 1, '2026-07-01', '2026-08-01', 'pending'),
    (800002, 2, 2, 1, '2026-07-01', '2026-08-01', 'pending');

-- (additional data for a test) 
-- in subscription_items
insert into subscription_items (
    id, period_id, plan_version_id,
    quantity, agreed_unit_price, effective_from, effective_to, status
)
values
    (800001, 800001, 1, 70, 30, '2026-07-01', '2026-08-01', 'pending'),
    (800002, 800002, 1, 40, 30, '2026-07-01', '2026-08-01', 'pending');

-- check if the data is ok and expected
with purchases as (
    select v.name, i.quantity, i.agreed_unit_price,
        i.quantity * i.agreed_unit_price as agreed_total,
        sum(i.quantity) over () as total_seats, p.payer_org_id
    from subscription_items as i
    join subscription_periods as p on i.period_id = p.id
    join plan_versions as v on v.id = i.plan_version_id
    where p.buying_group_org_id = 1
        and p.starts_on = '2026-07-01'
)

select *,
	case
    when total_seats >= 100 then agreed_total * 0.90
    else agreed_total
end as invoice_total
from purchases;
-- expected: payer 1 = 1890, payer 2 = 1080

-- adding to invoices for the complex case
insert into invoices (
    id, payer_org_id, document_no, kind,
    billing_start, billing_end, issued_at, status, order_key
)
values (
    800001, 1, 'TEST-INVOICE-800001', 'invoice',
    '2026-07-01', '2026-08-01', '2026-07-01 00:00:00+00', 'pending', 'order-001'
);

insert into invoices (
    id, payer_org_id, document_no, kind,
    billing_start, billing_end, issued_at, status, order_key
)
values (
    800002, 2, 'TEST-INVOICE-800002', 'invoice',
    '2026-07-01', '2026-08-01', '2026-07-01 00:00:00+00', 'pending', 'order-001'
);

-- calculate and add invoice items
with purchases as (
    select
        i.id as item_id,
        inv.id as invoice_id,
        i.quantity,
        i.agreed_unit_price,
        i.effective_from,
        i.effective_to,
        sum(i.quantity) over () as total_seats
    from subscription_items as i
    join subscription_periods as p
        on i.period_id = p.id
    join invoices as inv
        on inv.payer_org_id = p.payer_org_id
    where p.id in (800001, 800002)
        and inv.id in (800001, 800002)
)

insert into invoice_items (
    id, invoice_id, item_id, service_from, service_to,
    billed_quantity, unit_price, group_seats, discount_rate, line_amount
)
select
    item_id,
    invoice_id,
    item_id,
    effective_from,
    effective_to,
    quantity,
    agreed_unit_price,
    total_seats,
    case
        when total_seats >= 100 then 0.10
        else 0
    end as discount_rate,
    case
        when total_seats >= 100 then quantity * agreed_unit_price * 0.90
        else quantity * agreed_unit_price
    end as line_amount
from purchases
returning invoice_id, line_amount;

-- check the created invoices
-- expected: 1 line each, totals 1890 and 1080
select i.id, i.payer_org_id,
    count(ii.id) as lines_count,
    coalesce(sum(ii.line_amount), 0) as invoice_total
from invoices as i
left join invoice_items as ii on i.id = ii.invoice_id
where i.id in (800001, 800002)
group by i.id, i.payer_org_id
order by i.payer_org_id;

-- commit;

-- rollback;
