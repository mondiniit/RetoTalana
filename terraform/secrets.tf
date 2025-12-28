# Secret Manager para credenciales de base de datos
resource "google_secret_manager_secret" "db_password" {
  secret_id = "db-password"

  replication {
    user_managed {
      replicas {
        location = var.region
      }
    }
  }

  labels = {
    environment = var.environment
  }
}

# Secret Manager para secret key de Django
resource "google_secret_manager_secret" "django_secret_key" {
  secret_id = "django-secret-key"

   replication {
    user_managed {
      replicas {
        location = var.region
      }
    }
   }
  labels = {
    environment = var.environment
  }
}

# Service Account para workloads de GKE
resource "google_service_account" "workload_identity" {
  account_id   = "gke-workload-identity"
  display_name = "GKE Workload Identity Service Account"
}

# Otorgar permisos para acceder a secretos
resource "google_secret_manager_secret_iam_member" "db_password_accessor" {
  secret_id = google_secret_manager_secret.db_password.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.workload_identity.email}"
}

resource "google_secret_manager_secret_iam_member" "django_secret_key_accessor" {
  secret_id = google_secret_manager_secret.django_secret_key.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.workload_identity.email}"
}

# Otorgar rol de Cloud SQL Client
resource "google_project_iam_member" "cloud_sql_client" {
  project = var.project_id
  role    = "roles/cloudsql.client"
  member  = "serviceAccount:${google_service_account.workload_identity.email}"
}

