-- Негативний тест: Спроба перенесення відділу без адміністративних прав у дочірній компанії.

BEGIN;

SET LOCAL TIME ZONE 'UTC';

SELECT id
FROM subscriptions
WHERE id IN (1, 2)
ORDER BY id
FOR UPDATE; 


CREATE TEMP TABLE transfer_members
ON COMMIT DROP
AS
SELECT
    m.id AS old_membership_id,
    m.user_id,
    sa.id AS old_allocation_id,
    15000 + ROW_NUMBER() OVER (ORDER BY m.id) - 1
        AS new_membership_id,
    16000 + ROW_NUMBER() OVER (ORDER BY m.id) - 1
        AS new_allocation_id
FROM memberships AS m
JOIN seat_allocations AS sa
    ON sa.member_id = m.id
WHERE m.organisation_id = 1
  AND m.id BETWEEN 4 AND 15
  AND m.role = 'member'
  AND m.valid_from < '2026-06-15 12:00:00+00'
  AND m.valid_to IS NULL
  AND sa.item_id = 1
  AND sa.access_tier = 'Basic'
  AND sa.allocated_at < '2026-06-15 12:00:00+00'
  AND sa.released_at IS NULL;

SELECT *
FROM transfer_members
ORDER BY old_membership_id;


CREATE TEMP TABLE transfer_checks (
    rule_name text,
    passed boolean NOT NULL CHECK (passed)
) ON COMMIT DROP;

INSERT INTO transfer_checks
VALUES
    (
        'Valid corporate relationship',
        EXISTS (
            SELECT 1
            FROM organisations
            WHERE id = 2 AND parent_id = 1
        )
    ),
    (
        'Valid source administrator',
        is_active_admin(
            1, 1, '2026-06-15 12:00:00+00'
        )
    ),
    (
        'Valid target administrator',
        is_active_admin(
            1, 2, '2026-06-15 12:00:00+00'
        )
    ),
    (
        'All 12 employees selected',
        (SELECT COUNT(*) = 12 FROM transfer_members)
        AND
        (SELECT COUNT(DISTINCT old_membership_id) = 12
         FROM transfer_members)
    ),
    (
        'Enough target seats',
        available_seats(
            2, 'Basic', '2026-06-15 12:00:00+00'
        ) >= 12
    ),
    (
        'Both subscription items are active',
        (
            SELECT COUNT(*) = 2
            FROM subscription_items AS si
            JOIN subscription_periods AS sp
                ON sp.id = si.period_id
            JOIN subscriptions AS s
                ON s.id = sp.subscription_id
            WHERE si.id IN (1, 2)
              AND si.status = 'active'
              AND sp.status = 'active'
              AND sp.activated_at <=
                  '2026-06-15 12:00:00+00'
              AND sp.starts_on <= '2026-06-15'
              AND sp.ends_on > '2026-06-15'
              AND si.effective_from <= '2026-06-15'
              AND si.effective_to > '2026-06-15'
              AND s.created_at <=
                  '2026-06-15 12:00:00+00'
              AND (
                  s.closed_at IS NULL
                  OR s.closed_at >
                     '2026-06-15 12:00:00+00'
              )
              AND (
                  (si.id = 1 AND s.recipient_org_id = 1)
                  OR
                  (si.id = 2 AND s.recipient_org_id = 2)
              )
        )
    ),
    (
        'No existing target memberships',
        NOT EXISTS (
            SELECT 1
            FROM transfer_members AS tm
            WHERE is_active_member(
                tm.user_id, 2,
                '2026-06-15 12:00:00+00'
            )
        )
    ),
    (
        'No future allocations in affected items',
        NOT EXISTS (
            SELECT 1
            FROM seat_allocations
            WHERE item_id IN (1, 2)
              AND allocated_at >
                  '2026-06-15 12:00:00+00'
        )
    ),
    (
        'No additional active employee allocations',
        NOT EXISTS (
            SELECT 1
            FROM transfer_members AS tm
            JOIN seat_allocations AS sa
                ON sa.member_id = tm.old_membership_id
            WHERE sa.id <> tm.old_allocation_id
              AND (
                  sa.released_at IS NULL
                  OR sa.released_at >
                     '2026-06-15 12:00:00+00'
              )
        )
    );

ROLLBACK;

SELECT
    (SELECT COUNT(*)
     FROM memberships
     WHERE id BETWEEN 15000 AND 15011)
        AS new_memberships,

    (SELECT COUNT(*)
     FROM seat_allocations
     WHERE id BETWEEN 16000 AND 16011)
        AS new_allocations,

    available_seats(
        1, 'Basic', '2026-06-15 12:00:00+00'
    ) AS parent_free_basic,

    available_seats(
        2, 'Basic', '2026-06-15 12:00:00+00'
    ) AS child_free_basic;
