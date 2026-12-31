-- المرحلة 9 من 1ب: الجلسات من أجهزة أخرى. كل دخول جلسة يراها صاحبها وينهيها، والتجديد يتوقف على بقائها.

CREATE TABLE identity.session (
    id                uuid PRIMARY KEY,
    person_id         uuid NOT NULL REFERENCES identity.person(id) ON DELETE CASCADE, -- حذف المدرسة يحذف جلسات أشخاصها معهم
    client_id         text NOT NULL,                      -- staff-portal، guardian-app، ...
    profile_id        uuid REFERENCES identity.profile(id) ON DELETE SET NULL, -- آخر مدرسة عمل فيها بهذه الجلسة
    trusted_device_id uuid REFERENCES identity.trusted_device(id) ON DELETE SET NULL,
    browser           text CHECK (length(browser) <= 40),  -- ما يعرفه صاحبه: Chrome على Windows، لا نص المتصفح الكامل
    system            text CHECK (length(system) <= 40),
    ip_address        inet,                               -- آخر عنوان
    created_at        timestamptz NOT NULL DEFAULT now(),
    last_seen_at      timestamptz NOT NULL DEFAULT now(),
    expires_at        timestamptz NOT NULL,
    ended_at          timestamptz,
    end_reason        text CHECK (end_reason IN ('signed_out', 'by_owner', 'by_school', 'password_reset', 'account_stopped')),
    CHECK ((ended_at IS NULL) = (end_reason IS NULL))
);
CREATE INDEX session_person_idx ON identity.session (person_id);
CREATE INDEX session_profile_idx ON identity.session (profile_id);
CREATE INDEX session_device_idx ON identity.session (trusted_device_id);
CREATE INDEX session_expiry_idx ON identity.session (expires_at);
GRANT SELECT, INSERT, UPDATE, DELETE ON identity.session TO edu_app;

-- الجهاز الذي تصله الإشعارات مربوط بجلسته: إنهاؤها يوقف إشعاراته، فلا تصل لجوال مفقود. بلا مفتاح أجنبي: جدول وحدة أخرى.
ALTER TABLE notify.device ADD COLUMN session_id uuid;
CREATE INDEX device_session_idx ON notify.device (session_id);
