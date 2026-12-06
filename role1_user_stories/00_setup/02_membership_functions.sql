--Перевірка чинного членства користувача у конкретній компанії на заданий момент часу.

CREATE OR REPLACE FUNCTION is_active_member(
    p_user_id integer,
    p_organisation_id integer,
    p_at timestamptz
)
RETURNS boolean
LANGUAGE sql
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM memberships
        WHERE user_id = p_user_id
          AND organisation_id = p_organisation_id
          AND valid_from <= p_at
          AND (valid_to > p_at OR valid_to IS NULL)
    );
$$;

--Перевірка чинних адміністративних прав користувача у конкретній компанії.

CREATE OR REPLACE FUNCTION is_active_admin(
    p_user_id integer,
    p_organisation_id integer,
    p_at timestamptz
)
RETURNS boolean
LANGUAGE sql
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM memberships
        WHERE user_id = p_user_id
		  AND role = 'admin'
          AND organisation_id = p_organisation_id
          AND valid_from <= p_at
          AND (valid_to > p_at OR valid_to IS NULL)
    );
$$;