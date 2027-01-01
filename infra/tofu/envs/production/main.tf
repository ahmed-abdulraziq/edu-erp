# بيئة production. لا تُطبَّق قبل الكيان وحساب السحابة (خطة الأساس). الخطوات الأولى في infra/tofu/README-ar.md:
# حاوية الحالة ومفتاح تشفيرها يُنشآن مرة واحدة يدويًا، لأن هذه الحالة نفسها تُحفظ فيهما.
terraform {
  required_version = ">= 1.10"

  backend "gcs" {
    bucket = "edu-erp-production-tofu-state"
    prefix = "platform"
  }

  # الحالة فيها كلمات مرور ومفاتيح مولَّدة (secrets.tf): تُشفَّر بمفتاح KMS قبل أن تُكتب، ولا تُقرأ بدونه.
  encryption {
    key_provider "gcp_kms" "state" {
      kms_encryption_key = "projects/edu-erp-production/locations/me-central2/keyRings/tofu-state/cryptoKeys/state"
      key_length         = 32
    }
    method "aes_gcm" "state" {
      keys = key_provider.gcp_kms.state
    }
    state {
      method   = method.aes_gcm.state
      enforced = true
    }
    plan {
      method   = method.aes_gcm.state
      enforced = true
    }
  }
}

provider "google" {
  project = "edu-erp-production"
  region  = "me-central2"
}

provider "google-beta" {
  project = "edu-erp-production"
  region  = "me-central2"
}

module "platform" {
  source = "../../modules/platform-gcp"

  project_id            = "edu-erp-production"
  environment           = "production"
  node_machine_type     = "n2-standard-8"
  node_count_per_zone   = { min = 1, max = 4 }
  database_tier         = "db-perf-optimized-N-8"
  lock_backup_retention = true

  # شبكة المشغلين التي تصل إلى واجهة إدارة العنقود؛ تُحدد عند التجهيز
  control_plane_authorized_cidrs = {}
}

output "platform" {
  value = module.platform
}
