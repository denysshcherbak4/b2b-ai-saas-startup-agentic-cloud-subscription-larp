--Заборона створення циклічних зв'язків між компаніями.

CREATE OR REPLACE FUNCTION prevent_organisation_cycle()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF EXISTS (
        WITH RECURSIVE company_tree AS (
            SELECT id, name, parent_id
            FROM organisations
            WHERE id = NEW.id

            UNION

            SELECT o.id, o.name, o.parent_id
            FROM organisations AS o
            JOIN company_tree AS ct
                ON o.parent_id = ct.id
        )
        SELECT 1
        FROM company_tree
        WHERE id = NEW.parent_id
    ) THEN
        RAISE EXCEPTION 'Corporate hierarchy cycle detected';
    END IF;

    RETURN NEW;
END;
$$;

--Автоматичний запуск перевірки при створенні компанії або зміні її головної компанії.

CREATE TRIGGER trg_prevent_organisation_cycle
BEFORE INSERT OR UPDATE OF parent_id
ON organisations
FOR EACH ROW
EXECUTE FUNCTION prevent_organisation_cycle();
