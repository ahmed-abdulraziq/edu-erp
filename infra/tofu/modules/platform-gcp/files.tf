# ملفات المدارس (شهادات وشعارات): دلو في المنطقة نفسها. المحتوى مشفّر من التطبيق قبل أن يصل (مفتاح لكل ملف)،
# ثم بمفتاح files هنا. الصفوف في القاعدة، والاستعادة إلى لحظة تعيد الصفوف: فالكائن يجب أن يبقى بعد حذفه
# مدة أطول من نافذة الاستعادة (35 يومًا). الخدمة تحذف بعد 45 يومًا، والدلو يحتفظ بما حُذف أو استُبدل 45 أخرى.
resource "google_storage_bucket" "files" {
  project                     = var.project_id
  name                        = "${var.project_id}-edu-erp-files"
  location                    = upper(var.region)
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = false
  labels                      = local.labels

  encryption {
    default_kms_key_name = google_kms_crypto_key.keys["files"].id
  }

  versioning {
    enabled = true
  }

  lifecycle_rule {
    condition { days_since_noncurrent_time = 45 }
    action { type = "Delete" }
  }

  depends_on = [google_kms_crypto_key_iam_member.files]
}

# حساب للخدمة على هذا الدلو وحده: يكتب ويقرأ ويحذف الكائنات، ولا يغيّر إعداد الدلو ولا يمس نسخه القديمة.
resource "google_service_account" "files" {
  project      = var.project_id
  account_id   = "${local.name}-files"
  display_name = "edu-erp school files"
}

resource "google_project_iam_custom_role" "files" {
  project     = var.project_id
  role_id     = "eduErpFiles"
  title       = "edu-erp school files"
  permissions = ["storage.objects.create", "storage.objects.get", "storage.objects.delete"]
}

resource "google_storage_bucket_iam_member" "files" {
  bucket = google_storage_bucket.files.name
  role   = google_project_iam_custom_role.files.id
  member = google_service_account.files.member
}

# واجهة S3 لـ Cloud Storage تعمل بمفتاح HMAC. يُحفظ في الخزنة (secrets.tf)، ويُدوَّر فيها.
resource "google_storage_hmac_key" "files" {
  project               = var.project_id
  service_account_email = google_service_account.files.email
}
