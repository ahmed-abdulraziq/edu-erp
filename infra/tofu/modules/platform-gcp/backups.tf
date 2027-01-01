# النسخ الشهرية: تُحفظ سنة داخل المنطقة، بمفتاح backups لا مفتاح القاعدة، وبقفل احتفاظ في الإنتاج.
# يكتبها CronJob في infra/k8s/components/gcp/backup.yaml عبر تصدير Cloud SQL.
resource "google_storage_bucket" "monthly_backups" {
  project                     = var.project_id
  name                        = "${var.project_id}-edu-erp-monthly-backups"
  location                    = upper(var.region)
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = false
  labels                      = local.labels

  encryption {
    default_kms_key_name = google_kms_crypto_key.keys["backups"].id
  }

  retention_policy {
    retention_period = 365 * 24 * 60 * 60
    is_locked        = var.lock_backup_retention
  }

  lifecycle_rule {
    condition { age = 400 }
    action { type = "Delete" }
  }

  depends_on = [google_kms_crypto_key_iam_member.backups]
}

# التصدير يكتبه حساب خدمة القاعدة نفسه
resource "google_storage_bucket_iam_member" "sql_export" {
  bucket = google_storage_bucket.monthly_backups.name
  role   = "roles/storage.objectCreator"
  member = "serviceAccount:${google_sql_database_instance.main.service_account_email_address}"
}

# من يطلب التصدير: حساب خدمة مربوط بحساب backup-export في Kubernetes، بصلاحية التصدير وحدها
resource "google_project_iam_custom_role" "sql_exporter" {
  project     = var.project_id
  role_id     = "eduErpSqlExporter"
  title       = "edu-erp Cloud SQL exporter"
  permissions = ["cloudsql.instances.export", "cloudsql.instances.get"]
}

resource "google_service_account" "backup_export" {
  project      = var.project_id
  account_id   = "${local.name}-backup-export"
  display_name = "edu-erp monthly backup export"
}

resource "google_project_iam_member" "backup_export" {
  project = var.project_id
  role    = google_project_iam_custom_role.sql_exporter.id
  member  = google_service_account.backup_export.member
}

resource "google_service_account_iam_member" "backup_export_workload" {
  service_account_id = google_service_account.backup_export.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[edu-erp/backup-export]"
}
