-- same order and payer, different id and document number
-- expected: duplicate key error
savepoint before_duplicate;

insert into invoices (
    id, payer_org_id, document_no, kind,
    billing_start, billing_end, issued_at, status, order_key
)
values (
    800003, 1, 'TEST-INVOICE-800003', 'invoice',
    '2026-07-01', '2026-08-01', '2026-07-01 00:00:00+00', 'pending', 'order-001'
);

rollback to savepoint before_duplicate;

-- expected: 2 invoices
select count(*) as invoice_count
from invoices
where order_key = 'order-001';
