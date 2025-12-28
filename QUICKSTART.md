# Quick Start Guide - Reto Talana

Guía rápida para desplegar la arquitectura en GCP.

## Pasos Rápidos

### 1. Configuración Inicial (5 minutos)

```bash
# Autenticar en GCP
gcloud auth login
gcloud auth application-default login

# Configurar proyecto
gcloud config set project YOUR_PROJECT_ID

# Habilitar APIs
gcloud services enable compute.googleapis.com \
  container.googleapis.com \
  sqladmin.googleapis.com \
  servicenetworking.googleapis.com \
  secretmanager.googleapis.com
```

### 2. Terraform (10-15 minutos)

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Editar terraform.tfvars con tus valores

terraform init
terraform plan
terraform apply  # Esto toma ~15 minutos
```

### 3. Configurar Kubernetes (5 minutos)

```bash
# Conectar al cluster
gcloud container clusters get-credentials reto-talana-cluster \
  --zone us-central1

# Crear namespace y configs
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/configmap.yaml

# Crear secretos (ajusta los valores)
kubectl create secret generic django-secrets \
  --from-literal=DB_CONNECTION_NAME="$(terraform output -raw database_connection_name)" \
  --from-literal=DB_PASSWORD="TU_PASSWORD" \
  --from-literal=SECRET_KEY="$(openssl rand -hex 32)" \
  --from-literal=GOOGLE_CLOUD_PROJECT="YOUR_PROJECT_ID" \
  -n retotalana
```

### 4. Build y Deploy (5 minutos)

```bash
# Build imagen
cd django_app
docker build -t gcr.io/YOUR_PROJECT_ID/django-app:blue .
docker push gcr.io/YOUR_PROJECT_ID/django-app:blue

# Actualizar deployment con PROJECT_ID
sed -i '' "s/PROJECT_ID/YOUR_PROJECT_ID/g" ../k8s/deployment-blue.yaml
sed -i '' "s|CONNECTION_NAME|$(cd ../terraform && terraform output -raw database_connection_name)|g" ../k8s/deployment-blue.yaml

# Deploy
kubectl apply -f ../k8s/deployment-blue.yaml
kubectl apply -f ../k8s/service-blue.yaml
kubectl apply -f ../k8s/service-active.yaml
kubectl apply -f ../k8s/ingress.yaml
```

### 5. Verificar (2 minutos)

```bash
# Obtener IP
LB_IP=$(cd terraform && terraform output -raw load_balancer_ip)
echo "Load Balancer IP: $LB_IP"

# Probar
curl http://$LB_IP/health/
```

## Listo! 🎉

Tu aplicación debería estar corriendo en `http://$LB_IP`

Para más detalles, consulta [DEPLOYMENT.md](DEPLOYMENT.md)

