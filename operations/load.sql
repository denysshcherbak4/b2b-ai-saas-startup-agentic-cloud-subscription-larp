copy organisations (id, org_code, name, parent_id)
from '/data/organisations.csv'
with (format csv, header true);

copy users (id, email, full_name)
from '/data/users.csv'
with (format csv, header true);

copy memberships (id, organisation_id, user_id, role, valid_from, valid_to)
from '/data/memberships.csv'
with (format csv, header true);

copy plan_versions (id, plan_code, name, kind, basic_seats, pro_seats, version_no, list_price, terms, on_sale_from, on_sale_to)
from '/data/plan_versions.csv'
with (format csv, header true);

copy subscriptions (id, recipient_org_id, contract_code, created_at, closed_at)
from '/data/subscriptions.csv'
with (format csv, header true);

copy subscription_periods (id, subscription_id, payer_org_id, buying_group_org_id, starts_on, ends_on, status, activated_at)
from '/data/subscription_periods.csv'
with (format csv, header true);

copy subscription_items (id, source_item_id, period_id, plan_version_id, quantity, agreed_unit_price, effective_from, effective_to, status)
from '/data/subscription_items.csv'
with (format csv, header true);

copy seat_allocations (id, item_id, member_id, access_tier, allocated_by, released_by, allocated_at, released_at)
from '/data/seat_allocations.csv'
with (format csv, header true);

copy quantity_changes (id, operation_key, source_item_id, target_item_id, requested_by, approved_by, quantity_moved, effective_on, status, requested_at, applied_at)
from '/data/quantity_changes.csv'
with (format csv, header true);

copy change_members (change_id, member_id)
from '/data/change_members.csv'
with (format csv, header true);

copy invoices (id, payer_org_id, document_no, kind, billing_start, billing_end, issued_at, status, paid_at, payment_ref)
from '/data/invoices.csv'
with (format csv, header true);

copy invoice_items (id, original_line_id, invoice_id, item_id, service_from, service_to, billed_quantity, unit_price, group_seats, discount_rate, line_amount)
from '/data/invoice_items.csv'
with (format csv, header true);
