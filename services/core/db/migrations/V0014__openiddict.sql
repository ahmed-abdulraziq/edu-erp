-- المرحلة 2 من الأساس: تخزين OpenIddict (العملاء، والتفويضات، والرموز للإبطال والتجديد).
-- ما بين علامتي البداية والنهاية مولَّد من نموذج EF (AuthDbContext)، ويطابقه اختبار
-- OpenIddictSchemaTests؛ عند ترقية OpenIddict يُولَّد ترحيل جديد بالفرق، ولا يُعدَّل هذا.
-- لا مستأجر في هذه الجداول: الرمز يخص شخصًا، والمستأجر داخل حمولة الرمز.

-- BEGIN GENERATED

CREATE TABLE identity.oidc_application (
    "Id" text NOT NULL,
    "ApplicationType" character varying(50),
    "ClientId" character varying(100),
    "ClientSecret" text,
    "ClientType" character varying(50),
    "ConcurrencyToken" character varying(50),
    "ConsentType" character varying(50),
    "DisplayName" text,
    "DisplayNames" text,
    "JsonWebKeySet" text,
    "Permissions" text,
    "PostLogoutRedirectUris" text,
    "Properties" text,
    "RedirectUris" text,
    "Requirements" text,
    "Settings" text,
    CONSTRAINT "PK_oidc_application" PRIMARY KEY ("Id")
);

CREATE TABLE identity.oidc_scope (
    "Id" text NOT NULL,
    "ConcurrencyToken" character varying(50),
    "Description" text,
    "Descriptions" text,
    "DisplayName" text,
    "DisplayNames" text,
    "Name" character varying(200),
    "Properties" text,
    "Resources" text,
    CONSTRAINT "PK_oidc_scope" PRIMARY KEY ("Id")
);

CREATE TABLE identity.oidc_authorization (
    "Id" text NOT NULL,
    "ApplicationId" text,
    "ConcurrencyToken" character varying(50),
    "CreationDate" timestamp with time zone,
    "Properties" text,
    "Scopes" text,
    "Status" character varying(50),
    "Subject" character varying(400),
    "Type" character varying(50),
    CONSTRAINT "PK_oidc_authorization" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_oidc_authorization_oidc_application_ApplicationId" FOREIGN KEY ("ApplicationId") REFERENCES identity.oidc_application ("Id")
);

CREATE TABLE identity.oidc_token (
    "Id" text NOT NULL,
    "ApplicationId" text,
    "AuthorizationId" text,
    "ConcurrencyToken" character varying(50),
    "CreationDate" timestamp with time zone,
    "ExpirationDate" timestamp with time zone,
    "Payload" text,
    "Properties" text,
    "RedemptionDate" timestamp with time zone,
    "ReferenceId" character varying(100),
    "Status" character varying(50),
    "Subject" character varying(400),
    "Type" character varying(150),
    CONSTRAINT "PK_oidc_token" PRIMARY KEY ("Id"),
    CONSTRAINT "FK_oidc_token_oidc_application_ApplicationId" FOREIGN KEY ("ApplicationId") REFERENCES identity.oidc_application ("Id"),
    CONSTRAINT "FK_oidc_token_oidc_authorization_AuthorizationId" FOREIGN KEY ("AuthorizationId") REFERENCES identity.oidc_authorization ("Id")
);

CREATE UNIQUE INDEX "IX_oidc_application_ClientId" ON identity.oidc_application ("ClientId");

CREATE INDEX "IX_oidc_authorization_ApplicationId_Status_Subject_Type" ON identity.oidc_authorization ("ApplicationId", "Status", "Subject", "Type");

CREATE UNIQUE INDEX "IX_oidc_scope_Name" ON identity.oidc_scope ("Name");

CREATE INDEX "IX_oidc_token_ApplicationId_Status_Subject_Type" ON identity.oidc_token ("ApplicationId", "Status", "Subject", "Type");

CREATE INDEX "IX_oidc_token_AuthorizationId" ON identity.oidc_token ("AuthorizationId");

CREATE UNIQUE INDEX "IX_oidc_token_ReferenceId" ON identity.oidc_token ("ReferenceId");

-- END GENERATED

GRANT SELECT, INSERT, UPDATE, DELETE ON identity.oidc_application, identity.oidc_authorization,
    identity.oidc_scope, identity.oidc_token TO edu_app;
