# مفاتيح التشفير داخل المنطقة، كل غرض بمفتاحه (أهداف الجودة: النسخ بمفتاح غير مفتاح القاعدة)، وتدوير كل 90 يومًا.
# مفتاح تشفير الحقول الطبية ليس هنا: يحمله التطبيق نفسه (FieldEncryption)، فلا يقرأ النص من يملك القاعدة.
resource "google_kms_key_ring" "main" {
  project    = var.project_id
  name       = local.name
  location   = var.region
  depends_on = [google_project_service.apis]
}

resource "google_kms_crypto_key" "keys" {
  for_each        = toset(["database", "backups", "files", "secrets", "kubernetes"])
  name            = each.value
  key_ring        = google_kms_key_ring.main.id
  purpose         = "ENCRYPT_DECRYPT"
  rotation_period = "7776000s" # 90 يومًا
  labels          = local.labels

  lifecycle {
    prevent_destroy = true # حذف المفتاح يعني فقد كل ما شُفّر به
  }
}

resource "google_kms_crypto_key_iam_member" "database" {
  crypto_key_id = google_kms_crypto_key.keys["database"].id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = google_project_service_identity.sql.member
}

resource "google_kms_crypto_key_iam_member" "backups" {
  crypto_key_id = google_kms_crypto_key.keys["backups"].id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = "serviceAccount:${data.google_storage_project_service_account.gcs.email_address}"
}

resource "google_kms_crypto_key_iam_member" "files" {
  crypto_key_id = google_kms_crypto_key.keys["files"].id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = "serviceAccount:${data.google_storage_project_service_account.gcs.email_address}"
}

resource "google_kms_crypto_key_iam_member" "secrets" {
  crypto_key_id = google_kms_crypto_key.keys["secrets"].id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = google_project_service_identity.secretmanager.member
}

resource "google_kms_crypto_key_iam_member" "kubernetes" {
  crypto_key_id = google_kms_crypto_key.keys["kubernetes"].id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = "serviceAccount:service-${data.google_project.this.number}@container-engine-robot.iam.gserviceaccount.com"
}
