-- Перевіряємо залишок і зберігаємо зміни
SELECT si.quantity * pv.pro_seats AS pro_total, COUNT(sa.id) AS pro_used,
si.quantity * pv.pro_seats - COUNT(sa.id) AS pro_free
FROM subscription_items AS si
JOIN plan_versions AS pv ON pv.id = si.plan_version_id
LEFT JOIN seat_allocations AS sa
ON sa.item_id = si.id AND sa.access_tier = 'Pro' AND sa.released_at IS NULL
WHERE si.id = 1301 GROUP BY si.quantity, pv.pro_seats;

COMMIT;
