# Kubernetes مُدار إقليمي: العقد في مناطق الإتاحة الثلاث، بلا عناوين عامة، وواجهة الإدارة لشبكة المشغلين فقط.
resource "google_service_account" "nodes" {
  project      = var.project_id
  account_id   = "${local.name}-nodes"
  display_name = "edu-erp GKE nodes (minimal)"
}

resource "google_project_iam_member" "nodes" {
  for_each = toset([
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
    "roles/monitoring.viewer",
    "roles/stackdriver.resourceMetadata.writer",
    "roles/artifactregistry.reader",
  ])
  project = var.project_id
  role    = each.value
  member  = google_service_account.nodes.member
}

resource "google_container_cluster" "main" {
  project  = var.project_id
  name     = local.name
  location = var.region # إقليمي: لوحة التحكم والعقد في المناطق الثلاث

  network    = google_compute_network.main.id
  subnetwork = google_compute_subnetwork.nodes.id

  remove_default_node_pool = true
  initial_node_count       = 1
  deletion_protection      = var.deletion_protection

  release_channel {
    channel = "REGULAR"
  }

  # Dataplane V2: ينفّذ سياسات الشبكة في infra/k8s
  datapath_provider = "ADVANCED_DATAPATH"

  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = false
  }

  master_authorized_networks_config {
    dynamic "cidr_blocks" {
      for_each = var.control_plane_authorized_cidrs
      content {
        display_name = cidr_blocks.key
        cidr_block   = cidr_blocks.value
      }
    }
  }

  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  gateway_api_config {
    channel = "CHANNEL_STANDARD"
  }

  # الأسرار في etcd مشفرة بمفتاحنا
  database_encryption {
    state    = "ENCRYPTED"
    key_name = google_kms_crypto_key.keys["kubernetes"].id
  }

  security_posture_config {
    mode               = "BASIC"
    vulnerability_mode = "VULNERABILITY_BASIC"
  }

  maintenance_policy {
    recurring_window {
      # من ليلة الخميس 23:00 إلى الجمعة 11:00 بتوقيت الرياض (عطلة المدارس). أهداف الجودة تبدأ الصيانة ليلة الخميس،
      # وGKE يطلب 48 ساعة إتاحة للصيانة في كل 32 يومًا، فالنافذة 12 ساعة أسبوعيًا. الترقية متدرجة بعقدة زائدة
      # (upgrade_settings)، ومع نسختين لكل خدمة وحدود التعطل (PDB) لا تتوقف الخدمة.
      start_time = "2027-01-07T20:00:00Z"
      end_time   = "2027-01-08T08:00:00Z"
      recurrence = "FREQ=WEEKLY;BYDAY=TH"
    }
  }

  resource_labels = local.labels
  depends_on      = [google_kms_crypto_key_iam_member.kubernetes, google_project_service.apis]
}

resource "google_container_node_pool" "main" {
  project  = var.project_id
  name     = "main"
  location = var.region
  cluster  = google_container_cluster.main.name

  autoscaling {
    min_node_count = var.node_count_per_zone.min
    max_node_count = var.node_count_per_zone.max
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  upgrade_settings {
    max_surge       = 1
    max_unavailable = 0
  }

  node_config {
    machine_type    = var.node_machine_type
    disk_type       = "pd-balanced"
    disk_size_gb    = 100
    service_account = google_service_account.nodes.email
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]
    labels          = local.labels

    workload_metadata_config {
      mode = "GKE_METADATA" # هوية الحمل: القرون لا ترى هوية العقدة
    }

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }
  }
}
