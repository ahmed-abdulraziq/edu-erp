# PostgreSQL 16 مُدار (أهداف الجودة): عالي الإتاحة بين منطقتين، ونسخة يومية تُحفظ 35 يومًا، واسترجاع إلى أي لحظة
# في 35 يومًا (لذلك إصدار Enterprise Plus؛ Enterprise يقف عند 7 أيام). RPO الهدف 5 دقائق: سجل المعاملات مستمر.
# مشفرة بمفتاح database، على عنوان خاص فقط، وTLS إلزامي بشهادة يُتحقق من اسمها.
resource "google_sql_database_instance" "main" {
  project             = var.project_id
  name                = "${local.name}-db"
  region              = var.region
  database_version    = "POSTGRES_16"
  encryption_key_name = google_kms_crypto_key.keys["database"].id
  deletion_protection = var.deletion_protection

  settings {
    edition           = "ENTERPRISE_PLUS"
    tier              = var.database_tier
    availability_type = "REGIONAL"
    disk_type         = "PD_SSD"
    disk_size         = var.database_disk_gb
    disk_autoresize   = true
    user_labels       = local.labels

    ip_configuration {
      ipv4_enabled                                  = false
      private_network                               = google_compute_network.main.id
      enable_private_path_for_google_cloud_services = true
      ssl_mode                                      = "ENCRYPTED_ONLY"
      server_ca_mode                                = "GOOGLE_MANAGED_CAS_CA" # شهادة باسم المثيل، فيصلح VerifyFull
    }

    backup_configuration {
      enabled                        = true
      start_time                     = "21:00" # منتصف الليل بتوقيت الرياض
      location                       = var.region
      point_in_time_recovery_enabled = true
      transaction_log_retention_days = 35
      backup_retention_settings {
        retained_backups = 35
        retention_unit   = "COUNT"
      }
    }

    maintenance_window {
      day          = 4 # الخميس 20:00 UTC = ليلة الخميس 23:00 بتوقيت الرياض (نافذة الصيانة في أهداف الجودة)
      hour         = 20
      update_track = "stable"
    }

    insights_config {
      query_insights_enabled  = true
      record_application_tags = false
      record_client_address   = false
    }

    # النسخة الحية لدى المزوّد الثاني (docs/runbooks/region-loss-ar.md). تغييره يعيد تشغيل القاعدة، فهو من اليوم الأول
    database_flags {
      name  = "cloudsql.logical_decoding"
      value = "on"
    }
    database_flags {
      name  = "log_min_duration_statement"
      value = "1000"
    }
    database_flags {
      name  = "log_lock_waits"
      value = "on"
    }
  }

  depends_on = [google_service_networking_connection.private_services, google_kms_crypto_key_iam_member.database]
}

resource "google_sql_database" "databases" {
  for_each = toset(["edu_core", "edu_sis"])
  project  = var.project_id
  instance = google_sql_database_instance.main.name
  name     = each.value
}

# دور الترحيل وحده يُنشأ بالواجهة؛ أدوار الخدمات يُنشئها الترحيل بـ SQL (db/cloud/beforeMigrate.sql)
resource "google_sql_user" "migrator" {
  project  = var.project_id
  instance = google_sql_database_instance.main.name
  name     = "edu_migrator"
  password = random_password.database["edu_migrator"].result
}

# اسم المثيل في شهادته يُحل إلى عنوانه الخاص من داخل الشبكة
resource "google_dns_managed_zone" "database" {
  project    = var.project_id
  name       = "${local.name}-db"
  dns_name   = google_sql_database_instance.main.dns_name
  visibility = "private"
  private_visibility_config {
    networks {
      network_url = google_compute_network.main.id
    }
  }
}

resource "google_dns_record_set" "database" {
  project      = var.project_id
  managed_zone = google_dns_managed_zone.database.name
  name         = google_sql_database_instance.main.dns_name
  type         = "A"
  ttl          = 300
  rrdatas      = [google_sql_database_instance.main.private_ip_address]
}
