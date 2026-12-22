variable "project_id" {
  description = "مشروع Google Cloud للبيئة (مشروع لكل بيئة)."
  type        = string
}

variable "environment" {
  description = "staging أو production."
  type        = string
  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "environment must be staging or production."
  }
}

variable "region" {
  description = "داخل المملكة: الدمام (me-central2)، بثلاث مناطق إتاحة."
  type        = string
  default     = "me-central2"
  validation {
    condition     = startswith(var.region, "me-central2")
    error_message = "Data must stay in the Kingdom: only me-central2 (Dammam) is allowed."
  }
}

variable "node_machine_type" {
  description = "نوع عقد Kubernetes."
  type        = string
  default     = "n2-standard-4"
}

variable "node_count_per_zone" {
  description = "حدود التوسع التلقائي لكل منطقة إتاحة."
  type        = object({ min = number, max = number })
  default     = { min = 1, max = 3 }
}

variable "database_tier" {
  description = "حجم خادم القاعدة (إصدار Enterprise Plus: استرجاع إلى لحظة حتى 35 يومًا)."
  type        = string
  default     = "db-perf-optimized-N-4"
}

variable "database_disk_gb" {
  description = "الحجم الأولي لقرص القاعدة؛ يكبر تلقائيًا."
  type        = number
  default     = 100
}

variable "control_plane_authorized_cidrs" {
  description = "من يصل إلى واجهة إدارة العنقود (شبكة المشغلين). الواجهة غير مفتوحة للعموم."
  type        = map(string)
  default     = {}
}

variable "lock_backup_retention" {
  description = "قفل سياسة احتفاظ النسخ الشهرية (لا رجعة فيه: لا يُحذف شيء قبل سنة، ولا تُحذف الحاوية). يُفعَّل في الإنتاج."
  type        = bool
  default     = false
}

variable "deletion_protection" {
  description = "يمنع حذف العنقود والقاعدة بالخطأ."
  type        = bool
  default     = true
}
