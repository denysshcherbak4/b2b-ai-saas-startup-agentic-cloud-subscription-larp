--Розрахунок кількості вільних ліцензій для конкретної позиції підписки та типу доступу.

CREATE OR REPLACE FUNCTION available_seats(
    p_item_id integer,
    p_access_tier text,
    p_at timestamptz
)
RETURNS bigint
LANGUAGE sql
AS $$
    SELECT
        CASE
            WHEN p_access_tier = 'Basic'
                THEN si.quantity::bigint * pv.basic_seats
            WHEN p_access_tier = 'Pro'
                THEN si.quantity::bigint * pv.pro_seats
        END
        -
        (
            SELECT COUNT(*)
            FROM seat_allocations AS sa
            WHERE sa.item_id = si.id
              AND sa.access_tier = p_access_tier
              AND sa.allocated_at <= p_at
              AND (
                  sa.released_at > p_at
                  OR sa.released_at IS NULL
              )
        )
    FROM subscription_items AS si
    JOIN plan_versions AS pv
        ON si.plan_version_id = pv.id
    WHERE si.id = p_item_id;
$$;