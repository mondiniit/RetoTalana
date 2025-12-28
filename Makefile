.PHONY: help init-terraform plan-terraform apply-terraform destroy-terraform build-docker push-docker deploy-k8s connect-gke

help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Available targets:'
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-20s %s\n", $$1, $$2}'

init-terraform: ## Initialize Terraform
	cd terraform && terraform init

plan-terraform: ## Plan Terraform deployment
	cd terraform && terraform plan

apply-terraform: ## Apply Terraform configuration
	cd terraform && terraform apply

destroy-terraform: ## Destroy Terraform infrastructure
	cd terraform && terraform destroy

build-docker: ## Build Docker image
	@read -p "Enter project ID: " PROJECT_ID; \
	docker build -t gcr.io/$$PROJECT_ID/django-app:latest ./django_app

push-docker: ## Push Docker image to GCR
	@read -p "Enter project ID: " PROJECT_ID; \
	docker push gcr.io/$$PROJECT_ID/django-app:latest

connect-gke: ## Connect to GKE cluster
	@read -p "Enter project ID: " PROJECT_ID; \
	gcloud container clusters get-credentials reto-talana-cluster --zone us-central1 --project $$PROJECT_ID

deploy-k8s: ## Deploy to Kubernetes
	kubectl apply -f k8s/namespace.yaml
	kubectl apply -f k8s/configmap.yaml
	kubectl apply -f k8s/workload-identity.yaml
	kubectl apply -f k8s/deployment-blue.yaml
	kubectl apply -f k8s/service-blue.yaml
	kubectl apply -f k8s/service-active.yaml
	kubectl apply -f k8s/ingress.yaml
	kubectl apply -f k8s/network-policy.yaml

migrate-db: ## Run Django migrations
	@read -p "Enter project ID: " PROJECT_ID; \
	kubectl run django-migrate -it --rm \
		--image=gcr.io/$$PROJECT_ID/django-app:latest \
		--restart=Never \
		--overrides='{"spec":{"containers":[{"name":"django-migrate","image":"gcr.io/$$PROJECT_ID/django-app:latest","command":["python","manage.py","migrate"],"envFrom":[{"configMapRef":{"name":"django-config"}}],"env":[{"name":"DB_PASSWORD","valueFrom":{"secretKeyRef":{"name":"django-secrets","key":"DB_PASSWORD"}}}]}]}}' \
		-n retotalana

