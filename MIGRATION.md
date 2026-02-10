# Docker Compose to Terraform Migration Guide

This guide explains how to migrate from the Docker Compose setup to the Terraform Kubernetes module.

## Overview of Changes

### Docker Compose Setup
- Single host deployment
- Local volumes
- Docker network isolation
- Environment variables in .env file
- Profiles for CPU/GPU variants

### Kubernetes/Terraform Setup
- Distributed across cluster nodes
- PersistentVolumes with EBS
- Service-based networking (DNS)
- Kubernetes Secrets and ConfigMaps
- Conditional resources based on variables

## Step-by-Step Migration

### 1. Prerequisites

Before migrating, ensure you have:

- AWS EKS cluster running (or compatible Kubernetes cluster)
- `kubectl` configured to access your cluster
- Terraform >= 1.0 installed
- AWS CLI configured with appropriate permissions

### 2. Extract Current Configuration

From your Docker Compose environment, extract:

```bash
# Backup your current .env file
cp .env .env.backup

# Extract the key values you'll need
grep POSTGRES_PASSWORD .env
grep N8N_ENCRYPTION_KEY .env
grep N8N_USER_MANAGEMENT_JWT_SECRET .env
```

### 3. Create Terraform Configuration

Create a new directory for your Terraform deployment:

```bash
mkdir -p terraform/n8n-deployment
cd terraform/n8n-deployment

# Copy the module
cp -r ../n8n-kubernetes-module ./module

# Create your deployment configuration
touch main.tf variables.tf terraform.tfvars
```

### 4. Set Up Provider Configuration

Create `main.tf`:

```hcl
terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"  # Your AWS region
}

# Reference your EKS cluster
data "aws_eks_cluster" "main" {
  name = "your-cluster-name"  # Replace with your cluster name
}

data "aws_eks_cluster_auth" "main" {
  name = "your-cluster-name"
}

provider "kubernetes" {
  host                   = data.aws_eks_cluster.main.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.main.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.main.token
}

# Deploy the module
module "n8n" {
  source = "./module"

  postgres_password   = var.postgres_password
  n8n_encryption_key  = var.n8n_encryption_key
  n8n_jwt_secret      = var.n8n_jwt_secret
}

output "n8n_endpoint" {
  value = module.n8n.n8n_service_endpoint
}
```

### 5. Configure Variables

Create `variables.tf`:

```hcl
variable "postgres_password" {
  description = "PostgreSQL password"
  type        = string
  sensitive   = true
}

variable "n8n_encryption_key" {
  description = "N8N encryption key"
  type        = string
  sensitive   = true
}

variable "n8n_jwt_secret" {
  description = "N8N JWT secret"
  type        = string
  sensitive   = true
}
```

### 6. Set Secrets

Create `terraform.tfvars`:

```bash
# Using values from your .env
postgres_password = "your-postgres-password"
n8n_encryption_key = "your-encryption-key"
n8n_jwt_secret = "your-jwt-secret"
```

Never commit `terraform.tfvars` to version control. Add to `.gitignore`:

```bash
echo "terraform.tfvars" >> .gitignore
echo ".terraform/" >> .gitignore
echo "*.tfstate*" >> .gitignore
```

### 7. Initialize Terraform

```bash
terraform init
```

### 8. Plan Migration

```bash
terraform plan
```

Review the output to see what resources will be created.

### 9. Deploy

```bash
terraform apply
```

After confirmation, resources will be created.

### 10. Verify Deployment

```bash
# Check resources
kubectl get all -n n8n

# Check if N8N is ready
kubectl rollout status deployment/n8n -n n8n

# View logs
kubectl logs -n n8n -l app=n8n
```

## Configuration Mapping

### Docker Compose → Terraform

#### Services
```
docker-compose              → Terraform
postgres service            → kubernetes_stateful_set.postgres
n8n service                 → kubernetes_deployment.n8n
n8n-import service          → kubernetes_job.n8n_import
ollama service              → kubernetes_deployment.ollama
qdrant service              → kubernetes_deployment.qdrant
```

#### Volumes
```
docker-compose              → Terraform
postgres_storage            → kubernetes_persistent_volume_claim.postgres
n8n_storage                 → kubernetes_persistent_volume_claim.n8n
ollama_storage              → kubernetes_persistent_volume_claim.ollama
qdrant_storage              → kubernetes_persistent_volume_claim.qdrant
```

#### Networks
```
docker-compose              → Terraform
demo network                → kubernetes_namespace.n8n + kubernetes_service.*
```

#### Environment Variables
```
docker-compose              → Terraform
.env file                   → kubernetes_secret + kubernetes_config_map
Environment: DB_TYPE        → kubernetes_config_map.n8n_env
Secrets: N8N_ENCRYPTION_KEY → kubernetes_secret.n8n
```

#### Profiles (CPU/GPU)
```
docker-compose              → Terraform
profiles: ["cpu"]           → ollama_profile = "cpu"
profiles: ["gpu-nvidia"]    → ollama_profile = "gpu-nvidia"
profiles: ["gpu-amd"]       → ollama_profile = "gpu-amd"
```

## Data Migration

### Option 1: Backup and Restore

```bash
# In old Docker Compose environment
docker-compose down

# Backup PostgreSQL data
docker run --rm -v postgres_storage:/data \
  -v $(pwd):/backup postgres:16-alpine \
  tar czf /backup/postgres-backup.tar.gz -C /data .

# Copy to new cluster
kubectl cp postgres-backup.tar.gz n8n/n8n-postgres-0:/backup/ \
  -c postgres

# In new environment, restore
kubectl exec -it n8n/n8n-postgres-0 -c postgres -- \
  tar xzf /backup/postgres-backup.tar.gz -C /var/lib/postgresql/data
```

### Option 2: Re-import Demo Data

If you don't need to preserve old data:

```bash
# The module automatically imports demo data
# Just wait for the import job to complete

kubectl wait --for=condition=complete job/n8n-import -n n8n --timeout=300s
```

### Option 3: Export and Re-import Workflows

```bash
# From old environment - export workflows
docker-compose exec n8n n8n export:workflow --backup \
  --output=workflows-backup.json

# Upload to new environment
kubectl cp workflows-backup.json n8n/n8n-xxxx:/

# Import in new environment
kubectl exec -it n8n/n8n-xxxx -- \
  n8n import:workflow --input=/workflows-backup.json
```

## Performance Considerations

### Memory and CPU

Docker Compose defaults vs Kubernetes recommendations:

```hcl
# Increase for production
resource_limits = {
  n8n_cpu       = "2000m"   # From 1000m
  n8n_memory    = "2Gi"     # From 1Gi
  postgres_cpu  = "1000m"   # From 500m
  postgres_mem  = "1Gi"     # From 512Mi
  ollama_cpu    = "4000m"   # From 2000m
  ollama_memory = "8Gi"     # From 4Gi
  qdrant_cpu    = "1000m"   # From 500m
  qdrant_memory = "2Gi"     # From 1Gi
}
```

### Storage

Docker Compose used local storage. Terraform uses EBS by default:

```hcl
# Adjust sizes for your workload
postgres_storage_size = "50Gi"   # Increase if needed
n8n_storage_size      = "30Gi"
ollama_storage_size   = "100Gi"  # Large for models
qdrant_storage_size   = "50Gi"
```

### Network

Docker Compose used bridge networking. Kubernetes uses:

- **ClusterIP** (default): Internal communication only
- **LoadBalancer**: External access via AWS ELB
- **NodePort**: External access via node IPs

```hcl
# For external access
service_type = "LoadBalancer"  # Instead of internal ClusterIP
```

## Rollback Plan

If you need to revert to Docker Compose:

```bash
# Keep old data
docker-compose up -d

# Important: Your Kubernetes data is in EBS
# Can be recovered if needed
```

### Preserve Kubernetes Data

Before destroying Terraform resources:

```bash
# Export data from Kubernetes
kubectl get all -n n8n -o yaml > n8n-resources.yaml

# Backup database
kubectl exec -it n8n/n8n-postgres-0 -c postgres -- \
  pg_dump -U n8n -d n8n | gzip > n8n-db-backup.sql.gz

# To restore later
terraform destroy
# ... set up Docker Compose again ...
# Import data
```

## Troubleshooting Migration

### Services not starting

```bash
# Check pod status
kubectl get pods -n n8n

# View events
kubectl describe pod -n n8n <pod-name>

# Check logs
kubectl logs -n n8n <pod-name>
```

### Database migration issues

```bash
# Verify PostgreSQL is running
kubectl exec -it n8n/n8n-postgres-0 -c postgres -- \
  psql -U n8n -d n8n -c "SELECT version();"

# Check data
kubectl exec -it n8n/n8n-postgres-0 -c postgres -- \
  psql -U n8n -d n8n -c "\dt"
```

### GPU not available (for GPU deployments)

```bash
# Check GPU nodes
kubectl get nodes -L nvidia.com/gpu

# Check device plugin
kubectl get pods -n kube-system | grep nvidia

# Install if missing
kubectl apply -f https://raw.githubusercontent.com/NVIDIA/k8s-device-plugin/v0.13.0/nvidia-device-plugin.yml
```

## Post-Migration

### Update Your Deployment Process

```bash
# Old process
cd n8ntest
docker-compose up -d

# New process
cd terraform/n8n-deployment
terraform apply -var-file=terraform.tfvars
```

### Update Monitoring

```bash
# Docker Compose monitoring
docker-compose logs -f n8n

# Kubernetes monitoring
kubectl logs -n n8n -l app=n8n -f

# Check pod metrics
kubectl top pods -n n8n
```

### Update Access Method

```bash
# Docker Compose access
docker-compose ps
curl http://localhost:5678

# Kubernetes access
kubectl port-forward -n n8n svc/n8n 5678:5678
curl http://localhost:5678
```

## Cleanup Old Environment

After confirming Kubernetes deployment works:

```bash
# Stop Docker Compose
cd n8ntest
docker-compose down

# Remove volumes if not needed
docker-compose down -v

# Or keep for backup
docker volume ls | grep n8n
```

## Next Steps

1. **Add High Availability**: Scale N8N to multiple replicas
2. **Setup Ingress**: Use Kubernetes Ingress for external access
3. **Add Monitoring**: Deploy Prometheus and Grafana
4. **Add Auto-scaling**: Configure HPA for load-based scaling
5. **Setup Backup**: Implement scheduled database backups
6. **CI/CD Integration**: Automate deployments with your pipeline

## Comparison Summary

| Aspect | Docker Compose | Kubernetes (Terraform) |
|--------|---|---|
| **Deployment** | Single host | Cluster-wide |
| **Scaling** | Manual restart | Horizontal pod autoscaling |
| **Storage** | Local volumes | EBS persistent volumes |
| **Networking** | Bridge network | Service DNS |
| **Updates** | Container replacement | Rolling deployments |
| **Monitoring** | Docker logs | kubectl + Prometheus |
| **High Availability** | Single point of failure | Multi-node resilience |
| **GPU Support** | Profile-based | Variable-conditional resources |
| **Cost** | Local compute | Pay-per-use AWS |

## Support

Refer to the main [README.md](../README.md) for additional documentation and support options.
