create table organisations (
    id int primary key,
    org_code text not null unique,
    name text not null,
    parent_id int references organisations(id)
);

create table users (
	id int primary key, 
	email text not null unique,
	full_name text not null
);

create table memberships(
	id int primary key,
	organisation_id int not null references organisations(id),
	user_id int not null references users(id),
	role text not null,
	valid_from timestamptz not null,
	valid_to timestamptz
);

create table plan_versions (
	id int primary key,
	plan_code text not null,
	name text not null,
	kind text not null,
	basic_seats int not null,
	pro_seats int not null,
	version_no int not null,
	list_price numeric not null,
	terms text,
	on_sale_from date not null,
	on_sale_to date,
	unique (plan_code, version_no)
);

create table subscriptions (
	id int primary key,
	recipient_org_id int not null references organisations(id),
	contract_code text not null unique,
	created_at timestamptz not null,
	closed_at timestamptz
);

create table subscription_periods (
	id int primary key,
	subscription_id int not null references subscriptions(id),
	payer_org_id int not null references organisations(id),
	buying_group_org_id int not null references organisations(id),
	starts_on date not null,
	ends_on date not null,
	status text not null,
	activated_at timestamptz
);

create table subscription_items (
	id int primary key,
	source_item_id int references subscription_items(id),
	period_id int not null references subscription_periods(id),
	plan_version_id int not null references plan_versions(id),
	quantity int not null,
	agreed_unit_price numeric not null,
	effective_from date not null,
	effective_to date not null,
	status text not null
);

create table seat_allocations (
	id int primary key,
	item_id int not null references subscription_items(id),
	member_id int not null references memberships(id),
	access_tier text not null,
	allocated_by int not null references memberships(id),
	released_by int references memberships(id),
	allocated_at timestamptz not null,
	released_at timestamptz
);

create table quantity_changes (
	id int primary key,
	operation_key text not null unique,
	source_item_id int references subscription_items(id),
	target_item_id int references subscription_items(id),
	requested_by int not null references memberships(id),
	approved_by int references memberships(id),
	quantity_moved int not null,
	effective_on date not null,
	status text not null,
	requested_at timestamptz not null,
	applied_at timestamptz
);

create table change_members (
    change_id int references quantity_changes(id),
    member_id int references memberships(id),
    primary key (change_id, member_id)
);

create table invoices (
    id int primary key,
    payer_org_id int not null references organisations(id),
    document_no text not null unique,
    kind text not null,
    billing_start date not null,
    billing_end date not null,
    issued_at timestamptz not null,
    status text not null,
    paid_at timestamptz,
    payment_ref text unique,
    order_key text,
    unique (order_key, payer_org_id)
);

create table invoice_items (
    id int primary key,
    original_line_id int references invoice_items(id),
    invoice_id int not null references invoices(id),
    item_id int not null references subscription_items(id),
    service_from date not null,
    service_to date not null,
    billed_quantity int not null,
    unit_price numeric not null,
    group_seats int not null,
    discount_rate numeric not null,
    line_amount numeric not null
);
