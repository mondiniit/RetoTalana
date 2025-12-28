# Asignación de IP privada para Cloud SQL
resource "google_compute_global_address" "private_ip_address" {
  name          = "reto-talana-db-private-ip"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = google_compute_network.main.id
}

# VPC Peering para Cloud SQL
resource "google_service_networking_connection" "private_vpc_connection" {
  network                 = google_compute_network.main.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip_address.name]
}

# Instancia de Cloud SQL PostgreSQL
resource "google_sql_database_instance" "main" {
  name             = "reto-talana-postgres"
  database_version = var.database_version
  region           = var.region

  settings {
    tier              = var.database_tier
    availability_type = "ZONAL"

    # Habilitar backups
    backup_configuration {
      enabled                        = true
      start_time                     = "03:00"
      point_in_time_recovery_enabled = true
      transaction_log_retention_days = 7
    }

    # Habilitar alta disponibilidad (opcional, comentado para ahorrar costos)
    # availability_type = "REGIONAL"

    # Configuración de IP - solo IP privada
    ip_configuration {
      ipv4_enabled                                  = false
      private_network                               = google_compute_network.main.id
      enable_private_path_for_google_cloud_services = true
    }

    # Flags de base de datos para rendimiento
    database_flags {
      name  = "max_connections"
      value = "100"
    }

    # Ventana de mantenimiento
    maintenance_window {
      day          = 7
      hour         = 4
      update_track = "stable"
    }

    # Configuración de insights
    insights_config {
      query_insights_enabled  = true
      query_string_length     = 1024
      record_application_tags = true
      record_client_address   = true
    }

    # Protección contra eliminación
    deletion_protection_enabled = true
  }

  depends_on = [google_service_networking_connection.private_vpc_connection]
}

# Base de datos
resource "google_sql_database" "main" {
  name     = "retotalana_db"
  instance = google_sql_database_instance.main.name
}

# Usuario de base de datos
resource "google_sql_user" "main" {
  name     = "django_user"
  instance = google_sql_database_instance.main.name
  password = var.db_password
}

