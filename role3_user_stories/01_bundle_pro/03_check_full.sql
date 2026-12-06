-- Пробуємо видати зайняте Pro-місце працівнику 66
WITH request AS (
SELECT 16001 AS allocation_id, 66 AS member_id,  2 AS admin_id,
TIMESTAMPTZ '2026-06-15 14:06:00+00' AS at_time
)
INSERT INTO seat_allocations (id, item_id, member_id, access_tier, allocated_by, allocated_at)
SELECT r.allocation_id, si.id, m.id, 'Pro', a.id, r.at_time
FROM request AS r
JOIN subscription_items AS si ON si.id = 1301
JOIN plan_versions AS pv ON pv.id = si.plan_version_id
JOIN subscription_periods AS sp ON sp.id = si.period_id
JOIN subscriptions AS s ON s.id = sp.subscription_id
JOIN memberships AS a ON a.id = r.admin_id AND a.organisation_id = s.recipient_org_id
JOIN memberships AS m ON m.id = r.member_id
AND m.organisation_id = s.recipient_org_id
WHERE pv.kind = 'bundle' AND si.status = 'active'
AND sp.status = 'active' AND a.role = 'admin'
AND r.at_time >= sp.activated_at
AND r.at_time::date >= sp.starts_on AND r.at_time::date < sp.ends_on
AND r.at_time::date >= si.effective_from AND r.at_time::date < si.effective_to
AND r.at_time >= a.valid_from AND (a.valid_to IS NULL OR r.at_time < a.valid_to)
AND r.at_time >= m.valid_from AND (m.valid_to IS NULL OR r.at_time < m.valid_to)
AND NOT EXISTS (SELECT 1 FROM seat_allocations AS sa
WHERE sa.item_id = si.id AND sa.member_id = m.id AND sa.released_at IS NULL)
AND (SELECT COUNT(*) FROM seat_allocations AS sa
WHERE sa.item_id = si.id AND sa.access_tier = 'Pro' AND sa.released_at IS NULL)
< si.quantity * pv.pro_seats
RETURNING id, member_id, access_tier;

