# RetoTalana

Arquitectura de 3 capas en Google Cloud Platform desplegada con Terraform, Kubernetes (GKE) y CI/CD con estrategia Blue/Green.

## Arquitectura

```
Internet
   |
   v
[Load Balancer (HTTPS)]
   |
   v
[GKE Cluster - Django Application]
   |                    |
   v                    v
[Cloud SQL PostgreSQL]  [Secret Manager]
```

## Componentes

### Capa 1: Load Balancer
- Google Cloud Load Balancer (Global)
- SSL/TLS terminado
- Health checks automáticos
- Distribución de tráfico a múltiples instancias

### Capa 2: Aplicación Django
- Desplegada en Google Kubernetes Engine (GKE)
- Estrategia Blue/Green para despliegues sin downtime
- Auto-scaling horizontal y vertical
- Health checks y liveness probes

### Capa 3: Base de Datos
- Cloud SQL (PostgreSQL 15)
- IP privada solamente
- Backups automáticos
- Point-in-time recovery

## Características

✅ **Infraestructura como Código**: Todo desplegado con Terraform  
✅ **CI/CD**: Pipeline automatizado con GitHub Actions  
✅ **Blue/Green Deployment**: Despliegues sin downtime  
✅ **Seguridad**: 
   - VPC privada con firewalls restrictivos
   - Secrets en Google Secret Manager
   - Workload Identity para pods
   - Network policies en Kubernetes
   - IAM con permisos mínimos

✅ **Kubernetes**: Aplicación desplegada en GKE  
✅ **Monitoreo**: Health checks y logging integrado  
✅ **Alta Disponibilidad**: Múltiples réplicas y zonas

## Estructura del Proyecto

```
RetoTalana/
├── terraform/           # Infraestructura como código
│   ├── main.tf
│   ├── variables.tf
│   ├── vpc.tf           # Red y firewalls
│   ├── gke.tf           # Cluster Kubernetes
│   ├── database.tf      # Cloud SQL
│   ├── load_balancer.tf # Load Balancer
│   ├── secrets.tf       # Secret Manager
│   ├── iam.tf           # Permisos y service accounts
│   └── outputs.tf
├── django_app/          # Aplicación Django
│   ├── retotalana/
│   ├── Dockerfile
│   └── requirements.txt
├── k8s/                 # Manifiestos Kubernetes
│   ├── namespace.yaml
│   ├── deployment-blue.yaml
│   ├── deployment-green.yaml
│   ├── service-*.yaml
│   ├── ingress.yaml
│   ├── network-policy.yaml
│   └── workload-identity.yaml
├── .github/
│   └── workflows/
│       └── ci-cd.yml    # Pipeline CI/CD
└── DEPLOYMENT.md        # Guía de despliegue detallada
```

## Requisitos

- Google Cloud Platform account
- Terraform >= 1.0
- Google Cloud SDK
- kubectl
- Docker
- Git

## Inicio Rápido

1. **Clonar el repositorio**:
   ```bash
   git clone <repo-url>
   cd RetoTalana
   ```

2. **Configurar Terraform**:
   ```bash
   cd terraform
   cp terraform.tfvars.example terraform.tfvars
   # Editar terraform.tfvars con tus valores
   ```

3. **Desplegar infraestructura**:
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

4. **Configurar Kubernetes y desplegar aplicación**:
   Ver [DEPLOYMENT.md](DEPLOYMENT.md) para instrucciones detalladas.

## CI/CD Pipeline

El pipeline de GitHub Actions implementa:

1. **Test**: Ejecuta tests de Django y linting
2. **Build**: Construye imagen Docker y la sube a Google Container Registry
3. **Deploy**: 
   - Determina versión Blue/Green a desplegar
   - Despliega nueva versión
   - Ejecuta smoke tests
   - Cambia tráfico a nueva versión
   - Mantiene versión anterior para rollback

### Configurar Secrets en GitHub

1. Ve a Settings > Secrets and variables > Actions
2. Agrega:
   - `GCP_PROJECT_ID`: Tu project ID
   - `GCP_SA_KEY`: JSON del service account (obtener de `terraform output ci_cd_service_account_key`)

## Estrategia Blue/Green

- **Blue** y **Green** son dos deployments idénticos
- Solo uno está activo en cualquier momento
- El pipeline despliega en el ambiente inactivo
- Después de verificación, cambia el tráfico
- Rollback instantáneo cambiando el selector del servicio

## Seguridad

### Implementado

- ✅ VPC privada con subredes aisladas
- ✅ Firewall rules restrictivas
- ✅ Cloud SQL con IP privada solamente
- ✅ Google Secret Manager para credenciales
- ✅ Workload Identity para acceso seguro a recursos
- ✅ Network policies en Kubernetes
- ✅ Service Accounts con permisos mínimos
- ✅ SSL/TLS en Load Balancer

### Recomendaciones Adicionales

- Configurar WAF (Web Application Firewall)
- Habilitar Cloud Armor
- Configurar VPC Flow Logs
- Implementar audit logging
- Rotación automática de secretos

## Monitoreo y Logging

- Cloud Monitoring: Métricas de GKE y Cloud SQL
- Cloud Logging: Logs centralizados
- Health checks: `/health/` endpoint en la aplicación

## Costos Estimados

- **GKE** (3 nodos e2-medium): ~$150/mes
- **Cloud SQL** (db-f1-micro): ~$7/mes
- **Load Balancer**: ~$18/mes
- **Otros** (storage, networking): ~$5/mes

**Total**: ~$180/mes para producción

Para desarrollo, usar recursos más pequeños puede reducir el costo a ~$50/mes.

## Comandos Útiles

```bash
# Conectar al cluster
gcloud container clusters get-credentials reto-talana-cluster \
  --zone us-central1

# Ver pods
kubectl get pods -n retotalana

# Ver logs
kubectl logs -f deployment/django-app-blue -n retotalana

# Rollback manual
kubectl patch service django-app-active -n retotalana \
  -p '{"spec":{"selector":{"version":"blue"}}}'

# Ejecutar migrations
kubectl run django-migrate --image=gcr.io/PROJECT/django-app:blue \
  --restart=Never --rm -it -n retotalana -- python manage.py migrate
```

## Documentación

- [DEPLOYMENT.md](DEPLOYMENT.md) - Guía completa de despliegue
- [Terraform Documentation](https://www.terraform.io/docs)
- [GKE Documentation](https://cloud.google.com/kubernetes-engine/docs)
- [Django Documentation](https://docs.djangoproject.com/)

## Soporte

Para problemas o preguntas, revisa:
1. La sección de Troubleshooting en DEPLOYMENT.md
2. Logs de Kubernetes: `kubectl logs`
3. Logs de Terraform: Revisa el output de `terraform apply`

## Licencia

Este proyecto es parte de un reto técnico.
