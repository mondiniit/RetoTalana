# Guía de Despliegue - Reto Talana

Esta guía describe cómo desplegar la arquitectura de 3 capas en Google Cloud Platform.

## Prerrequisitos

1. **Cuenta de Google Cloud Platform** con facturación habilitada
2. **Terraform** >= 1.0 instalado
3. **Google Cloud SDK (gcloud)** instalado y configurado
4. **kubectl** instalado
5. **Docker** instalado
6. **Cuenta de GitHub** para CI/CD (opcional pero recomendado)

## Paso 1: Configurar Google Cloud

### 1.1 Autenticación

```bash
gcloud auth login
gcloud auth application-default login
```

### 1.2 Crear Proyecto (si es necesario)

```bash
gcloud projects create YOUR_PROJECT_ID --name="Reto Talana"
gcloud config set project YOUR_PROJECT_ID
```

### 1.3 Habilitar APIs necesarias

```bash
gcloud services enable \
  compute.googleapis.com \
  container.googleapis.com \
  sqladmin.googleapis.com \
  servicenetworking.googleapis.com \
  secretmanager.googleapis.com \
  artifactregistry.googleapis.com \
  cloudbuild.googleapis.com
```

### 1.4 Crear bucket para estado de Terraform

```bash
gsutil mb -p YOUR_PROJECT_ID -l us-central1 gs://reto-talana-terraform-state
gsutil versioning set on gs://reto-talana-terraform-state
```

## Paso 2: Configurar Terraform

### 2.1 Copiar archivo de variables

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

### 2.2 Editar terraform.tfvars

Edita `terraform.tfvars` y configura:
- `project_id`: Tu ID de proyecto de GCP
- `db_password`: Contraseña segura para la base de datos
- `domain_name`: Tu dominio (opcional, para SSL)

### 2.3 Inicializar Terraform

```bash
terraform init
```

### 2.4 Revisar plan de despliegue

```bash
terraform plan
```

### 2.5 Desplegar infraestructura

```bash
terraform apply
```

Esto creará:
- VPC y subredes
- Cluster de GKE
- Instancia de Cloud SQL (PostgreSQL)
- Load Balancer (IP estática)
- Secret Manager
- Service Accounts y permisos IAM

**Nota**: El despliegue puede tardar 15-20 minutos.

### 2.6 Guardar outputs importantes

```bash
terraform output -json > ../terraform-outputs.json
```

## Paso 3: Configurar Kubernetes

### 3.1 Conectar a el cluster

```bash
gcloud container clusters get-credentials reto-talana-cluster \
  --zone us-central1 \
  --project YOUR_PROJECT_ID
```

### 3.2 Obtener información necesaria

```bash
# Obtener IP privada de Cloud SQL
DB_PRIVATE_IP=$(terraform output -raw database_private_ip)

# Obtener connection name
DB_CONNECTION_NAME=$(terraform output -raw database_connection_name)

# Obtener email del service account de workload identity
WORKLOAD_SA=$(terraform output -raw workload_identity_service_account)
```

### 3.3 Crear namespace

```bash
kubectl apply -f k8s/namespace.yaml
```

### 3.4 Configurar Workload Identity

Edita `k8s/workload-identity.yaml` y reemplaza `WORKLOAD_IDENTITY_SA_EMAIL` con el email obtenido.

Aplica el binding:

```bash
# Primero, crear el binding en GCP
gcloud iam service-accounts add-iam-policy-binding \
  $WORKLOAD_SA \
  --role roles/iam.workloadIdentityUser \
  --member "serviceAccount:YOUR_PROJECT_ID.svc.id.goog[retotalana/workload-identity-sa]"

# Luego aplicar el manifest
kubectl apply -f k8s/workload-identity.yaml
```

### 3.5 Crear secretos de Kubernetes

```bash
kubectl create secret generic django-secrets \
  --from-literal=DB_CONNECTION_NAME="$DB_CONNECTION_NAME" \
  --from-literal=DB_PASSWORD="TU_PASSWORD" \
  --from-literal=SECRET_KEY="$(openssl rand -hex 32)" \
  --from-literal=GOOGLE_CLOUD_PROJECT="YOUR_PROJECT_ID" \
  -n retotalana
```

### 3.6 Actualizar ConfigMap

```bash
kubectl apply -f k8s/configmap.yaml
```

## Paso 4: Construir y desplegar la aplicación Django

### 4.1 Configurar Docker para GCP

```bash
gcloud auth configure-docker
```

### 4.2 Construir imagen Docker

```bash
cd django_app
docker build -t gcr.io/YOUR_PROJECT_ID/django-app:blue .
docker push gcr.io/YOUR_PROJECT_ID/django-app:blue
docker tag gcr.io/YOUR_PROJECT_ID/django-app:blue gcr.io/YOUR_PROJECT_ID/django-app:green
docker push gcr.io/YOUR_PROJECT_ID/django-app:green
```

### 4.3 Actualizar manifiestos de Kubernetes

Edita los archivos de deployment y reemplaza:
- `PROJECT_ID` con tu proyecto ID
- `CONNECTION_NAME` con el connection name de Cloud SQL

```bash
sed -i '' "s/PROJECT_ID/YOUR_PROJECT_ID/g" k8s/deployment-blue.yaml
sed -i '' "s/PROJECT_ID/YOUR_PROJECT_ID/g" k8s/deployment-green.yaml
sed -i '' "s|CONNECTION_NAME|$DB_CONNECTION_NAME|g" k8s/deployment-blue.yaml
sed -i '' "s|CONNECTION_NAME|$DB_CONNECTION_NAME|g" k8s/deployment-green.yaml
```

### 4.4 Desplegar aplicación

```bash
# Desplegar versión blue
kubectl apply -f k8s/deployment-blue.yaml

# Crear servicios
kubectl apply -f k8s/service-blue.yaml
kubectl apply -f k8s/service-active.yaml

# Desplegar ingress
kubectl apply -f k8s/ingress.yaml

# Aplicar políticas de red
kubectl apply -f k8s/network-policy.yaml
```

### 4.5 Ejecutar migraciones de base de datos

```bash
kubectl run django-migrate -it --rm \
  --image=gcr.io/YOUR_PROJECT_ID/django-app:blue \
  --restart=Never \
  --overrides='
{
  "spec": {
    "containers": [{
      "name": "django-migrate",
      "image": "gcr.io/YOUR_PROJECT_ID/django-app:blue",
      "command": ["python", "manage.py", "migrate"],
      "envFrom": [{"configMapRef": {"name": "django-config"}}],
      "env": [
        {"name": "DB_HOST", "valueFrom": {"secretKeyRef": {"name": "django-secrets", "key": "DB_HOST"}}},
        {"name": "DB_PASSWORD", "valueFrom": {"secretKeyRef": {"name": "django-secrets", "key": "DB_PASSWORD"}}}
      ]
    }]
  }
}' \
  -n retotalana
```

### 4.6 Obtener IP del Load Balancer

```bash
kubectl get ingress django-app-ingress -n retotalana
```

O desde Terraform:

```bash
terraform output load_balancer_ip
```

## Paso 5: Configurar CI/CD con GitHub Actions

### 5.1 Obtener credenciales de Service Account

```bash
terraform output -raw ci_cd_service_account_key | base64 -d > ci-cd-key.json
```

### 5.2 Configurar secretos en GitHub

Ve a tu repositorio en GitHub > Settings > Secrets and variables > Actions

Agrega los siguientes secretos:
- `GCP_PROJECT_ID`: Tu project ID
- `GCP_SA_KEY`: Contenido del archivo `ci-cd-key.json`

### 5.3 El pipeline se ejecutará automáticamente

Cada push a `main` activará el pipeline que:
1. Ejecuta tests
2. Construye la imagen Docker
3. Determina la versión (blue/green)
4. Despliega la nueva versión
5. Ejecuta smoke tests
6. Cambia el tráfico a la nueva versión

## Estrategia Blue/Green

El despliegue usa una estrategia Blue/Green:

1. **Blue** y **Green** son dos deployments idénticos
2. Solo uno está activo (definido en `service-active.yaml`)
3. El pipeline:
   - Despliega nueva versión en el ambiente inactivo
   - Ejecuta smoke tests
   - Cambia el servicio activo al nuevo ambiente
   - Mantiene el ambiente anterior para rollback rápido

### Rollback manual

Si necesitas hacer rollback:

```bash
# Cambiar de green a blue
kubectl patch service django-app-active -n retotalana \
  -p '{"spec":{"selector":{"version":"blue"}}}'

# O viceversa
kubectl patch service django-app-active -n retotalana \
  -p '{"spec":{"selector":{"version":"green"}}}'
```

## Verificación

### Verificar estado del cluster

```bash
kubectl get nodes
kubectl get pods -n retotalana
kubectl get services -n retotalana
kubectl get ingress -n retotalana
```

### Verificar base de datos

```bash
gcloud sql instances describe reto-talana-postgres
```

### Probar la aplicación

```bash
LB_IP=$(terraform output -raw load_balancer_ip)
curl http://$LB_IP/health/
curl http://$LB_IP/
```

## Consideraciones de Seguridad Implementadas

✅ **Networking**:
- VPC privada con subredes separadas
- Firewall rules restrictivas
- Private IP para Cloud SQL
- Network policies en Kubernetes

✅ **Secrets**:
- Google Secret Manager para credenciales
- Workload Identity para acceso seguro
- Secrets de Kubernetes encriptados

✅ **IAM**:
- Service Accounts con permisos mínimos necesarios
- Workload Identity para pods
- Roles específicos por función

✅ **Firewalls**:
- Reglas restrictivas por defecto
- Solo tráfico necesario permitido
- Health checks permitidos desde rangos específicos

## Costos Estimados

- GKE Cluster (3 nodos e2-medium): ~$150/mes
- Cloud SQL (db-f1-micro): ~$7/mes
- Load Balancer: ~$18/mes
- Storage (Terraform state, imágenes): ~$5/mes

**Total aproximado**: ~$180/mes

Para desarrollo/testing, considera usar:
- Nodos preemptibles
- db-f1-micro para base de datos
- Reducir número de nodos

## Troubleshooting

### Problemas comunes

1. **Pods no pueden conectarse a Cloud SQL**:
   - Verificar que el cloud-sql-proxy esté corriendo
   - Verificar connection name correcto
   - Verificar firewall rules

2. **Load Balancer no funciona**:
   - Verificar que el ingress esté creado
   - Verificar que el servicio esté disponible
   - Revisar logs del ingress: `kubectl logs -n kube-system -l app=glbc`

3. **Migrations fallan**:
   - Verificar credenciales de base de datos
   - Verificar conectividad de red
   - Ejecutar manualmente desde un pod

### Comandos útiles

```bash
# Ver logs de la aplicación
kubectl logs -f deployment/django-app-blue -n retotalana

# Describir pod para debug
kubectl describe pod <pod-name> -n retotalana

# Ejecutar shell en pod
kubectl exec -it <pod-name> -n retotalana -- /bin/bash

# Ver eventos
kubectl get events -n retotalana --sort-by='.lastTimestamp'
```

## Siguientes Pasos

- [ ] Configurar dominio personalizado y SSL
- [ ] Configurar monitoreo (Cloud Monitoring, Prometheus)
- [ ] Configurar alertas
- [ ] Configurar backups automáticos
- [ ] Implementar autoscaling horizontal
- [ ] Configurar logging centralizado (Cloud Logging)

