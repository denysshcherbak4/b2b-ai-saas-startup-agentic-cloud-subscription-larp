-- Сесія A: блокуємо пакет і переходимо до сесії B
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT id FROM subscription_items WHERE id  = 1301 FOR UPDATE;

-- Сесія A: виконуємо обмін і підтверджуємо зміни
WITH request AS (
SELECT TIMESTAMPTZ '2026-06-15 14:05:00+00' AS at_time
), closed AS (
UPDATE seat_allocations AS old SET released_at = r.at_time, released_by = 2
FROM request AS r
WHERE old.id IN (16000, 16001) AND old.item_id = 1301
AND old.released_at IS NULL
AND (SELECT COUNT(*) FROM seat_allocations AS sa
WHERE sa.item_id = 1301 AND sa.released_at IS NULL
AND ((sa.id = 16000 AND sa.member_id = 65 AND sa.access_tier = 'Pro')
OR (sa.id = 16001 AND sa.member_id = 66 AND sa.access_tier = 'Basic'))) = 2
AND EXISTS (
SELECT 1 FROM subscription_items AS si
JOIN plan_versions AS pv ON pv.id = si.plan_version_id
JOIN subscription_periods AS sp ON sp.id = si.period_id
JOIN subscriptions AS s ON s.id = sp.subscription_id
JOIN memberships AS a ON a.id = 2
AND a.organisation_id = s.recipient_org_id
WHERE si.id = 1301 AND si.status = 'active'
AND sp.status = 'active' AND a.role = 'admin'
AND r.at_time >= sp.activated_at
AND r.at_time::date >= sp.starts_on AND r.at_time::date < sp.ends_on
AND r.at_time::date >= si.effective_from AND r.at_time::date < si.effective_to
AND r.at_time >= a.valid_from AND (a.valid_to IS NULL OR r.at_time < a.valid_to)
AND (SELECT COUNT(*) FROM memberships AS m
WHERE m.id IN (65, 66) AND m.organisation_id = s.recipient_org_id
AND r.at_time >= m.valid_from AND (m.valid_to IS NULL OR r.at_time < m.valid_to)) = 2
AND (SELECT COUNT(*) FROM seat_allocations AS sa WHERE sa.item_id = si.id
AND sa.access_tier = 'Basic' AND sa.released_at IS NULL) <= si.quantity * pv.basic_seats
AND (SELECT COUNT(*) FROM seat_allocations AS sa WHERE sa.item_id = si.id
AND sa.access_tier = 'Pro' AND sa.released_at IS NULL) <= si.quantity * pv.pro_seats
)
RETURNING old.id
)
INSERT INTO seat_allocations (id, item_id, member_id, access_tier, allocated_by, allocated_at)
SELECT v.id, 1301, v.member_id, v.tier, 2, r.at_time
FROM (VALUES (16021, 65, 'Basic'), (16022, 66, 'Pro')) AS v(id, member_id, tier)
JOIN request AS r ON true
WHERE (SELECT COUNT(*) FROM closed) = 2
RETURNING id, member_id, access_tier;
COMMIT;
