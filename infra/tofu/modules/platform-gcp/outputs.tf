output "cluster_name" {
  value = google_container_cluster.main.name
}

output "gateway_address" {
  description = "يُوجَّه إليه نطاقا البوابة والتطبيق."
  value       = google_compute_address.gateway.address
}

output "egress_address" {
  description = "عنوان الخروج الثابت، لقوائم السماح لدى مزوّدي البريد والرسائل والدفع."
  value       = google_compute_address.nat.address
}

output "image_registry" {
  value = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.images.repository_id}"
}

output "database_instance" {
  value = google_sql_database_instance.main.name
}

output "monthly_backup_bucket" {
  value = google_storage_bucket.monthly_backups.name
}

output "files_bucket" {
  value = google_storage_bucket.files.name
}

output "external_secrets_service_account" {
  value = google_service_account.external_secrets.email
}
