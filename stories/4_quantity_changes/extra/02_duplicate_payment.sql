-- Частина 4, кейс 8: повторне повідомлення про оплату.
-- Адмін попросив перевести працівника 4 на Pro. Виставили доплату. Платіжна система надіслала
-- "оплачено, платіж PAY-UPG-0001", а через хвилину те саме повідомлення ще раз.
-- Правило: оплату записуємо лише в рахунок, який ще чекає оплати (where status = 'pending'),
-- тож друге повідомлення змінює 0 рядків. Той самий payment_ref база двічі не приймає (unique).
-- Кожен блок виконуємо окремо, дані не змінюються (rollback).

-- Блок 1. Дубль повідомлення нічого не змінює.
-- Очікуємо: рахунок paid, payment_ref PAY-UPG-0001, час оплати від першого повідомлення (12:00 UTC),
-- заявка paid, платежів з цим номером 1.
begin;

-- заявка: працівник 4 на Pro з 16.06
insert into quantity_changes (id, operation_key, source_item_id, requested_by, quantity_moved, effective_on, status, requested_at)
values (5001, 'case8-upgrade-ceo', 1, 1, 1, '2026-06-16', 'requested', '2026-06-15 10:00:00+00');
insert into change_members (change_id, member_id) values (5001, 4);

-- рахунок на доплату, чекає оплати
insert into invoices (id, payer_org_id, document_no, kind, billing_start, billing_end, issued_at, status)
values (5001, 1, 'INV-2026-0001-UPG1', 'upgrade', '2026-06-16', '2026-07-01', '2026-06-15 10:05:00+00', 'pending');

-- перше повідомлення про оплату: UPDATE 1 і UPDATE 1
update invoices set status = 'paid', paid_at = '2026-06-15 12:00:00+00', payment_ref = 'PAY-UPG-0001'
where id = 5001 and status = 'pending';
update quantity_changes set status = 'paid' where id = 5001 and status = 'requested';

-- те саме повідомлення вдруге: UPDATE 0 і UPDATE 0
update invoices set status = 'paid', paid_at = '2026-06-15 12:01:00+00', payment_ref = 'PAY-UPG-0001'
where id = 5001 and status = 'pending';
update quantity_changes set status = 'paid' where id = 5001 and status = 'requested';

-- перевірка
select i.status as invoice_status, i.payment_ref, i.paid_at, q.status as request_status,
       (select count(*) from invoices where payment_ref = 'PAY-UPG-0001') as payments_with_this_ref
from invoices i join quantity_changes q on q.id = 5001
where i.id = 5001;

rollback;

-- Блок 2. Той самий номер платежу на іншому рахунку відхиляється.
-- Очікуємо помилку: duplicate key value violates unique constraint "invoices_payment_ref_key".
-- Після помилки окремо виконати rollback.
begin;
insert into invoices (id, payer_org_id, document_no, kind, billing_start, billing_end, issued_at, status, paid_at, payment_ref)
values (5002, 1, 'INV-2026-0001-UPG2', 'upgrade', '2026-06-16', '2026-07-01', '2026-06-15 10:05:00+00', 'paid', '2026-06-15 12:00:00+00', 'PAY-2026-0001');
rollback;
