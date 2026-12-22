# الشبكة. النطاقات تطابق infra/k8s/components/gcp (سياسات الشبكة وعناوين الوكلاء الموثوقين).
locals {
  name = "edu-erp"
  cidr = {
    nodes       = "10.10.0.0/20"
    proxy_only  = "10.10.64.0/23" # موازن الأحمال الإقليمي
    pods        = "10.16.0.0/14"
    services    = "10.20.0.0/20"
    private_svc = "10.30.0.0/20" # القاعدة المُدارة (Private Service Access)
  }
  labels = { app = local.name, environment = var.environment, managed-by = "opentofu" }
}

resource "google_compute_network" "main" {
  project                 = var.project_id
  name                    = local.name
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"
  depends_on              = [google_project_service.apis]
}

resource "google_compute_subnetwork" "nodes" {
  project                  = var.project_id
  name                     = "${local.name}-nodes"
  region                   = var.region
  network                  = google_compute_network.main.id
  ip_cidr_range            = local.cidr.nodes
  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = local.cidr.pods
  }
  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = local.cidr.services
  }

  log_config {
    aggregation_interval = "INTERVAL_5_MIN"
    flow_sampling        = 0.2
  }
}

resource "google_compute_subnetwork" "proxy_only" {
  project       = var.project_id
  name          = "${local.name}-proxy-only"
  region        = var.region
  network       = google_compute_network.main.id
  ip_cidr_range = local.cidr.proxy_only
  purpose       = "REGIONAL_MANAGED_PROXY"
  role          = "ACTIVE"
}

# العقد بلا عناوين عامة؛ الخروج (البريد والرسائل ومزوّد الدفع لاحقًا) عبر NAT بعنوان ثابت يُعطى للمزوّدين
resource "google_compute_router" "main" {
  project = var.project_id
  name    = local.name
  region  = var.region
  network = google_compute_network.main.id
}

resource "google_compute_address" "nat" {
  project = var.project_id
  name    = "${local.name}-nat"
  region  = var.region
}

resource "google_compute_router_nat" "main" {
  project                            = var.project_id
  name                               = local.name
  region                             = var.region
  router                             = google_compute_router.main.name
  nat_ip_allocate_option             = "MANUAL_ONLY"
  nat_ips                            = [google_compute_address.nat.self_link]
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

# عنوان البوابة العامة الثابت (Gateway في infra/k8s/components/gcp يطلبه بالاسم)
resource "google_compute_address" "gateway" {
  project      = var.project_id
  name         = "${local.name}-gateway"
  region       = var.region
  address_type = "EXTERNAL"
  network_tier = "PREMIUM"
}

# القاعدة المُدارة على عنوان خاص داخل الشبكة، بلا عنوان عام
resource "google_compute_global_address" "private_services" {
  project       = var.project_id
  name          = "${local.name}-private-services"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  address       = split("/", local.cidr.private_svc)[0]
  prefix_length = tonumber(split("/", local.cidr.private_svc)[1])
  network       = google_compute_network.main.id
}

resource "google_service_networking_connection" "private_services" {
  network                 = google_compute_network.main.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_services.name]
}
