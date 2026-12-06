-- 1. Корпоративна структура та членство. Обмеження цілісності даних.

--Дозволені лише визначені ролі.
ALTER TABLE memberships
ADD CONSTRAINT check_membership_role
CHECK (role IN ('admin', 'member'));

--Членство не може завершитися раніше, ніж почалося, або в момент його початку.
ALTER TABLE memberships
ADD CONSTRAINT check_membership_dates
CHECK (valid_to > valid_from OR valid_to IS NULL);

-- Компанія не може бути власною головною компанією.
ALTER TABLE organisations
ADD CONSTRAINT check_no_self_parent
CHECK (id != parent_id);


--Періоди членства одного користувача в одній компанії не можуть перетинатися.

CREATE EXTENSION IF NOT EXISTS btree_gist;

ALTER TABLE memberships
ADD CONSTRAINT check_no_overlapping_memberships
EXCLUDE USING gist (
    user_id WITH =,
    organisation_id WITH =,
    tstzrange(valid_from, valid_to, '[)') WITH &&
);

-- 4. Зміни кількості (роль 4). Обмеження для заявок quantity_changes.

-- Кількість у заявці більша за нуль; напрямок задають source_item_id і target_item_id.
ALTER TABLE quantity_changes
ADD CONSTRAINT chk_quantity_moved_positive
CHECK (quantity_moved > 0);

-- У заявці заповнена хоча б одна з позицій: зменшити (source), докупити (target) або перенести (обидві).
ALTER TABLE quantity_changes
ADD CONSTRAINT chk_source_or_target
CHECK (source_item_id IS NOT NULL OR target_item_id IS NOT NULL);
