-- Active allocations by item and access tier.
-- before: 0.27 ms, after: 0.05 ms
create index idx_allocations_active
on seat_allocations (item_id, access_tier)
where released_at is null;

-- Subscription periods by buying group and start date.
-- before: 0.15 ms, after: 0.16 ms (index not used)
create index idx_periods_group_start
on subscription_periods (buying_group_org_id, starts_on);
