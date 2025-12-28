output "cluster_name" {
  description = "Nombre del cluster GKE"
  value       = google_container_cluster.main.name
}

output "cluster_endpoint" {
  description = "Endpoint del cluster GKE"
  value       = google_container_cluster.main.endpoint
}

output "database_connection_name" {
  description = "Nombre de conexión de Cloud SQL"
  value       = google_sql_database_instance.main.connection_name
  sensitive   = true
}

output "database_private_ip" {
  description = "Dirección IP privada de Cloud SQL"
  value       = google_sql_database_instance.main.private_ip_address
  sensitive   = true
}

output "load_balancer_ip" {
  description = "Dirección IP del load balancer"
  value       = google_compute_global_address.lb_ip.address
}

output "workload_identity_service_account" {
  description = "Email del service account de Workload Identity"
  value       = google_service_account.workload_identity.email
}

output "project_id" {
  description = "ID del proyecto de GCP"
  value       = var.project_id
}

output "ci_cd_service_account_key" {
  description = "Clave del service account para CI/CD (codificada en base64)"
  value       = google_service_account_key.ci_cd_key.private_key
  sensitive   = true
}

output "ci_cd_service_account_email" {
  description = "Email del service account de CI/CD"
  value       = google_service_account.ci_cd.email
}

