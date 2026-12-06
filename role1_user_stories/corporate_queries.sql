-- Кількість чинних працівників та адміністраторів у головній та дочірній компаніях.

SELECT
    o.id AS organisation_id,
    o.name AS organisation_name,
    COUNT(m.id) FILTER (
        WHERE m.role = 'admin'
    ) AS administrators,
    COUNT(m.id) FILTER (
        WHERE m.role = 'member'
    ) AS employees,
    COUNT(m.id) AS total_memberships
FROM organisations AS o
LEFT JOIN memberships AS m
    ON o.id = m.organisation_id
    AND m.valid_from <= '2026-06-15 12:00:00+00'
    AND (
        m.valid_to > '2026-06-15 12:00:00+00'
        OR m.valid_to IS NULL
    )
WHERE o.id IN (1, 2)
GROUP BY o.id, o.name
ORDER BY o.id;


-- Історія перенесення працівників між компаніями зі збереженням інформації про їхні ліцензії.

SELECT
    u.id AS user_id,
    u.full_name,
    source_org.name AS source_organisation,
    target_org.name AS target_organisation,
    old_m.valid_to AS transferred_at,
    old_sa.access_tier AS previous_access,
    new_sa.access_tier AS new_access
FROM memberships AS old_m
JOIN memberships AS new_m
    ON old_m.user_id = new_m.user_id
    AND old_m.valid_to = new_m.valid_from
JOIN users AS u
    ON u.id = old_m.user_id
JOIN organisations AS source_org
    ON source_org.id = old_m.organisation_id
JOIN organisations AS target_org
    ON target_org.id = new_m.organisation_id
JOIN seat_allocations AS old_sa
    ON old_sa.member_id = old_m.id
    AND old_sa.released_at = old_m.valid_to
JOIN seat_allocations AS new_sa
    ON new_sa.member_id = new_m.id
    AND new_sa.allocated_at = new_m.valid_from
WHERE old_m.organisation_id = 1
  AND new_m.organisation_id = 2
  AND old_m.valid_to = '2026-06-15 12:00:00+00'
ORDER BY u.id;