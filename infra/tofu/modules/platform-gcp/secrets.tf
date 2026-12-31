# أسرار الخدمات في Secret Manager، إقليمية داخل المنطقة، مشفرة بمفتاح secrets. الأسماء هي ما تطلبه infra/k8s/secrets.
# تُولَّد القيم الأولى هنا (وتبقى في الحالة المشفرة، envs/*/main.tf)، وما يُدوَّر بعد ذلك يُدوَّر في الخزنة
# (docs/runbooks/key-rotation-ar.md)، فلا تعيده البنية إلى قيمته الأولى (ignore_changes).
locals {
  database_users = ["edu_migrator", "edu_core_app", "edu_core_ops", "edu_core_relay", "edu_sis_app", "edu_sis_relay"]
  token_keys = {
    "signing-current"     = 17520 # ساعة: سنتان. OpenIddict يوقّع بالأبعد انتهاءً
    "signing-previous"    = 8760
    "encryption-current"  = 17520
    "encryption-previous" = 8760
  }
}

resource "random_password" "database" {
  for_each = toset(local.database_users)
  length   = 40
  special  = false # تدخل في سلاسل الاتصال والروابط بلا ترميز
}

resource "random_password" "rabbitmq" {
  for_each = toset(["core-api", "sis-api"])
  length   = 40
  special  = false
}

resource "random_password" "sis_service" {
  length  = 48
  special = false
}

resource "random_bytes" "field_key" {
  length = 32 # AES-256
}

resource "random_bytes" "core_field_key" {
  length = 32
}

resource "tls_private_key" "token" {
  for_each  = local.token_keys
  algorithm = "RSA"
  rsa_bits  = 3072
}

resource "tls_self_signed_cert" "token" {
  for_each              = local.token_keys
  private_key_pem       = tls_private_key.token[each.key].private_key_pem
  validity_period_hours = each.value
  allowed_uses          = startswith(each.key, "signing") ? ["digital_signature"] : ["key_encipherment"]
  subject {
    common_name  = "edu-erp core ${each.key} (${var.environment})"
    organization = "edu-erp"
  }
}

locals {
  secrets = merge(
    { for user in local.database_users : "edu-erp-db-${user}" => random_password.database[user].result },
    { for user, pw in random_password.rabbitmq : "edu-erp-rabbitmq-${user}" => pw.result },
    {
      "edu-erp-db-host"                 = trimsuffix(google_sql_database_instance.main.dns_name, ".")
      "edu-erp-db-server-ca"            = join("\n", [for ca in google_sql_database_instance.main.server_ca_cert : ca.cert])
      "edu-erp-core-sis-service-secret" = random_password.sis_service.result
      "edu-erp-smtp"                    = jsonencode({ username = "", password = "" }) # تُملأ بحساب مزوّد البريد
      "edu-erp-sis-field-keys" = jsonencode({
        FieldEncryption__CurrentVersion = "1"
        FieldEncryption__Keys__1        = random_bytes.field_key.base64
      })
      "edu-erp-core-field-keys" = jsonencode({
        FieldEncryption__CurrentVersion = "1"
        FieldEncryption__Keys__1        = random_bytes.core_field_key.base64
      })
      "edu-erp-core-billing" = jsonencode({ Billing__MoyasarSecretKey = "", Billing__MoyasarPublishableKey = "" }) # يُملآن بمفتاحي حسابنا
      # مزوّدا الرسائل، الأساسي ثم الاحتياطي: تُملأ بعد التعاقد
      "edu-erp-core-sms" = jsonencode({
        Notifications__Sms__Providers__0__Key        = ""
        Notifications__Sms__Providers__0__ReceiptKey = ""
        Notifications__Sms__Providers__1__Key        = ""
        Notifications__Sms__Providers__1__ReceiptKey = ""
      })
      "edu-erp-sis-files" = jsonencode({
        Files__AccessKey = google_storage_hmac_key.files.access_id
        Files__SecretKey = google_storage_hmac_key.files.secret
      })
    },
    { for name, _ in local.token_keys : "edu-erp-core-token-${name}" => jsonencode({
      certificate = tls_self_signed_cert.token[name].cert_pem
      private_key = tls_private_key.token[name].private_key_pem
    }) },
  )
  # ما يُدوَّر يدويًا بعد الإنشاء
  rotated = toset(concat(["edu-erp-smtp", "edu-erp-sis-field-keys", "edu-erp-core-field-keys", "edu-erp-core-billing", "edu-erp-core-sms"], [for name, _ in local.token_keys : "edu-erp-core-token-${name}"]))
}

# أسرار إقليمية: القيمة وبياناتها الوصفية داخل المنطقة، لا نسخة عامة بمواقع منسوخة.
resource "google_secret_manager_regional_secret" "secrets" {
  for_each  = nonsensitive(toset(keys(local.secrets)))
  project   = var.project_id
  location  = var.region
  secret_id = each.value
  labels    = local.labels

  customer_managed_encryption {
    kms_key_name = google_kms_crypto_key.keys["secrets"].id
  }

  depends_on = [google_kms_crypto_key_iam_member.secrets]
}

resource "google_secret_manager_regional_secret_version" "generated" {
  for_each    = nonsensitive(setsubtract(toset(keys(local.secrets)), local.rotated))
  secret      = google_secret_manager_regional_secret.secrets[each.value].id
  secret_data = local.secrets[each.value]
}

resource "google_secret_manager_regional_secret_version" "initial" {
  for_each    = local.rotated
  secret      = google_secret_manager_regional_secret.secrets[each.value].id
  secret_data = local.secrets[each.value]

  lifecycle {
    ignore_changes = [secret_data, enabled]
  }
}

# External Secrets Operator يقرأ الأسرار بهوية الحمل (ClusterSecretStore في infra/k8s/README-ar.md)
resource "google_service_account" "external_secrets" {
  project      = var.project_id
  account_id   = "${local.name}-external-secrets"
  display_name = "edu-erp External Secrets Operator"
}

resource "google_secret_manager_regional_secret_iam_member" "external_secrets" {
  for_each  = google_secret_manager_regional_secret.secrets
  project   = var.project_id
  location  = var.region
  secret_id = each.value.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = google_service_account.external_secrets.member
}

resource "google_service_account_iam_member" "external_secrets_workload" {
  service_account_id = google_service_account.external_secrets.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[external-secrets/external-secrets]"
}
