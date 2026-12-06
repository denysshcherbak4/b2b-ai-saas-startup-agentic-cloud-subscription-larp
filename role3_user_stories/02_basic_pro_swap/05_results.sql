-- Сесія A: перевіряємо результат
SELECT member_id, COUNT(*) AS total_records,
SUM(CASE WHEN released_at IS NOT NULL THEN 1 ELSE 0 END) AS closed_records,
MAX(CASE WHEN released_at IS NULL THEN access_tier END) AS current_tier
FROM seat_allocations WHERE item_id = 1301 AND member_id IN (65, 66)
GROUP BY member_id ORDER BY member_id;

SELECT pv.basic_seats * si.quantity AS basic_total,
COUNT(sa.id) FILTER (WHERE sa.access_tier = 'Basic') AS basic_used,
pv.pro_seats * si.quantity AS pro_total,
COUNT(sa.id) FILTER (WHERE sa.access_tier = 'Pro') AS pro_used
FROM subscription_items AS si JOIN plan_versions AS pv ON pv.id = si.plan_version_id
LEFT JOIN seat_allocations AS sa ON sa.item_id = si.id AND sa.released_at IS NULL
WHERE si.id = 1301 GROUP BY si.quantity, pv.basic_seats, pv.pro_seats;
