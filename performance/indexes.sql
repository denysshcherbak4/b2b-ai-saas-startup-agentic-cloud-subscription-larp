-- Active allocations by item and access tier.
-- before: 0.27 ms, after: 0.05 ms
create index idx_allocations_active
on seat_allocations (item_id, access_tier)
where released_at is null;
