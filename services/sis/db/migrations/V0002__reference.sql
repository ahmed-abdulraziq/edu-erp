-- sis-data-model.sql baseline, part 2: reference
-- ---------------------------------------------------------------------
-- 0) نسخ مرجعية من النواة  (ref)
-- كل صف يحمل version المالك؛ المستهلك لا يطبّق حدثًا أقدم (كتالوج الأحداث 1.3).
-- ---------------------------------------------------------------------

CREATE TABLE ref.person (
    person_id        uuid PRIMARY KEY,
    display_name     jsonb NOT NULL,
    preferred_locale text NOT NULL,
    status           text NOT NULL,           -- active, locked, merged, anonymized
    merged_into_id   uuid,
    version          integer NOT NULL
);

CREATE TABLE ref.profile (
    tenant_id        uuid NOT NULL,
    profile_id       uuid NOT NULL,
    person_id        uuid NOT NULL REFERENCES ref.person(person_id),
    kind             text NOT NULL,
    status           text NOT NULL,           -- active, suspended, ended
    version          integer NOT NULL,
    PRIMARY KEY (tenant_id, profile_id)
);

CREATE TABLE ref.entitlement (
    tenant_id        uuid NOT NULL,
    feature_code     text NOT NULL,
    lifecycle_state  text NOT NULL,
    enabled          boolean NOT NULL,
    limit_value      numeric,
    overage          text,
    set_version      integer NOT NULL,        -- aggregate.version للقطة EntitlementChanged
    PRIMARY KEY (tenant_id, feature_code)
);

CREATE TABLE ref.tenant_policy (
    tenant_id                uuid PRIMARY KEY,
    student_login_min_grade  smallint NOT NULL,
    version                  integer NOT NULL
);

CREATE TABLE ref.organization (
    tenant_id        uuid PRIMARY KEY,
    organization_id  uuid NOT NULL,
    name             jsonb NOT NULL,
    timezone         text NOT NULL,
    calendar         text NOT NULL,
    version          integer NOT NULL
);

CREATE TABLE ref.group_link (
    link_id                  uuid PRIMARY KEY,
    school_tenant_id         uuid NOT NULL,
    group_tenant_id          uuid,
    valid_from               date NOT NULL,
    valid_to                 date,
    student_data_visibility  text NOT NULL,
    family_index_opt_in      boolean NOT NULL,
    version                  integer NOT NULL
);
