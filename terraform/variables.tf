variable "project_id" {
  description = "ID del proyecto de GCP"
  type        = string
}

variable "region" {
  description = "Región de GCP"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "Zona de GCP"
  type        = string
  default     = "us-central1-a"
}

variable "cluster_name" {
  description = "Nombre del cluster GKE"
  type        = string
  default     = "reto-talana-cluster"
}

variable "node_count" {
  description = "Número de nodos en el cluster GKE"
  type        = number
  default     = 3
}

variable "machine_type" {
  description = "Tipo de máquina para nodos GKE"
  type        = string
  default     = "e2-medium"
}

variable "database_tier" {
  description = "Tier para la instancia de Cloud SQL"
  type        = string
  default     = "db-f1-micro"
}

variable "database_version" {
  description = "Versión de PostgreSQL"
  type        = string
  default     = "POSTGRES_15"
}

variable "environment" {
  description = "Nombre del ambiente"
  type        = string
  default     = "production"
}

variable "db_password" {
  description = "Contraseña de la base de datos"
  type        = string
  sensitive   = true
}

variable "domain_name" {
  description = "Nombre de dominio para certificado SSL"
  type        = string
  default     = ""
}

