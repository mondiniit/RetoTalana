# Reservar una dirección IP estática para el load balancer
resource "google_compute_global_address" "lb_ip" {
  name         = "reto-talana-lb-ip"
  address_type = "EXTERNAL"
  ip_version   = "IPV4"
}

# Nota: Para GKE, el Load Balancer se creará vía Kubernetes Ingress
# Esta IP será usada por el recurso ingress
# La configuración real del load balancer se hace mediante manifiestos de Kubernetes

