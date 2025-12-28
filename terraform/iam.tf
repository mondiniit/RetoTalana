# Service Account para pipeline CI/CD
resource "google_service_account" "ci_cd" {
  account_id   = "ci-cd-service-account"
  display_name = "CI/CD Service Account"
}

# Otorgar permisos necesarios para CI/CD
resource "google_project_iam_member" "ci_cd_gke_admin" {
  project = var.project_id
  role    = "roles/container.developer"
  member  = "serviceAccount:${google_service_account.ci_cd.email}"
}

resource "google_project_iam_member" "ci_cd_storage_admin" {
  project = var.project_id
  role    = "roles/storage.admin"
  member  = "serviceAccount:${google_service_account.ci_cd.email}"
}

resource "google_project_iam_member" "ci_cd_artifact_registry" {
  project = var.project_id
  role    = "roles/artifactregistry.writer"
  member  = "serviceAccount:${google_service_account.ci_cd.email}"
}

# Clave de Service Account para CI/CD (para GitHub Actions)
resource "google_service_account_key" "ci_cd_key" {
  service_account_id = google_service_account.ci_cd.name
  public_key_type    = "TYPE_X509_PEM_FILE"
}

# Binding de Workload Identity para Kubernetes Service Account
resource "google_service_account_iam_member" "workload_identity_binding" {
  service_account_id = google_service_account.workload_identity.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[retotalana/workload-identity-sa]"
}

