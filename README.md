# N8N Kubernetes Module

This Terraform module converts the n8n Docker Compose setup into a complete Kubernetes deployment with all services running on AWS EKS.

## Overview

This module deploys the following components:

- **PostgreSQL**: Database backend (StatefulSet with persistent storage)
- **N8N**: Workflow automation platform (Deployment)
- **Ollama**: LLM inference engine with CPU/GPU support (Deployment)
- **Qdrant**: Vector database (Deployment)

## Architecture

```
┌─────────────────────────────────────┐
│      Kubernetes Namespace: n8n      │
├─────────────────────────────────────┤
│                                     │
│  ┌──────────┐  ┌──────────┐       │
│  │   N8N    │  │ Ollama   │       │
│  │(Deployment)│(Deployment)       │
│  └────┬─────┘  └──────────┘       │
│       │                            │
│  ┌────┴──────┐  ┌──────────┐      │
│  │ PostgreSQL │  │  Qdrant  │      │
│  │(StatefulSet) (Deployment)      │
│  └───────────┘  └──────────┘      │
│       ▲              ▲               │
│   Storage ─────  Storage            │
│                                     │
└─────────────────────────────────────┘
```

## Prerequisites

1. **Kubernetes Cluster**: AWS EKS or compatible cluster
2. **kubectl** configured to access your cluster
3. **Terraform**: >= 1.0
4. **AWS IAM permissions** for EBS volumes and EC2 instances

## Installation

### 1. Create a Root Terraform Module

Create a `main.tf` file in a new directory to use this module:

```hcl
terraform {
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
  region = "us-east-1"  # Change to your region
}

provider "kubernetes" {
  host                   = data.aws_eks_cluster.main.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.main.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.main.token
}

data "aws_eks_cluster" "main" {
  name = "your-cluster-name"  # Set your cluster name
}

data "aws_eks_cluster_auth" "main" {
  name = "your-cluster-name"  # Set your cluster name
}

module "n8n" {
  source = "./n8n-kubernetes-module"

  # Required sensitive variables
  postgres_password       = var.postgres_password
  n8n_encryption_key      = var.n8n_encryption_key
  n8n_jwt_secret          = var.n8n_jwt_secret

  # Optional configurations
  namespace               = "n8n"
  environment             = "production"
  ollama_profile          = "cpu"  # or "gpu-nvidia" or "gpu-amd"
  enable_demo_data_import = true
  service_type            = "LoadBalancer"

  # Resource customization
  n8n_replicas            = 1
  postgres_storage_size   = "20Gi"
  n8n_storage_size        = "10Gi"
  ollama_storage_size     = "50Gi"
  qdrant_storage_size     = "20Gi"
}

# Outputs
output "n8n_endpoint" {
  value       = module.n8n.n8n_service_endpoint
  description = "N8N service endpoint within the cluster"
}

output "namespace" {
  value       = module.n8n.namespace
  description = "Kubernetes namespace"
}
```

### 2. Create Variables File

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

### 3. Create Terraform Variables File

Create `terraform.tfvars` (or use `-var` flags):

```bash
postgres_password    = "your-secure-password"
n8n_encryption_key   = "your-encryption-key"
n8n_jwt_secret       = "your-jwt-secret"
```

## Usage

### Deploy the Module

```bash
# Initialize Terraform
terraform init

# Validate the configuration
terraform validate

# Review the planned changes
terraform plan

# Apply the changes
terraform apply
```

### Access N8N

Once deployed, you can access N8N through:

1. **Port Forwarding** (for ClusterIP service):
```bash
kubectl port-forward -n n8n svc/n8n 5678:5678
# Then open http://localhost:5678
```

2. **LoadBalancer** (if service_type = "LoadBalancer"):
```bash
kubectl get svc -n n8n n8n -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

### Monitor Deployment

```bash
# Check deployments
kubectl get deployments -n n8n

# Check pods
kubectl get pods -n n8n

# View logs
kubectl logs -n n8n -l app=n8n -f

# Check services
kubectl get svc -n n8n
```

## Variables

### Essential Variables

| Variable | Description | Type | Default |
|----------|-------------|------|---------|
| `postgres_password` | PostgreSQL password (sensitive) | string | ❌ Required |
| `n8n_encryption_key` | N8N encryption key (sensitive) | string | ❌ Required |
| `n8n_jwt_secret` | N8N JWT secret (sensitive) | string | ❌ Required |

### Namespace & Naming

| Variable | Description | Type | Default |
|----------|-------------|------|---------|
| `namespace` | Kubernetes namespace | string | `n8n` |
| `environment` | Environment name | string | `dev` |
| `deployment_name` | Base name for resources | string | `n8n` |

### Database Configuration

| Variable | Description | Type | Default |
|----------|-------------|------|---------|
| `postgres_user` | PostgreSQL username | string | `n8n` |
| `postgres_db` | PostgreSQL database name | string | `n8n` |
| `postgres_image` | PostgreSQL image | string | `postgres:16-alpine` |
| `postgres_storage_size` | PostgreSQL storage size | string | `10Gi` |

### N8N Configuration

| Variable | Description | Type | Default |
|----------|-------------|------|---------|
| `n8n_image` | N8N image | string | `n8nio/n8n:latest` |
| `n8n_port` | N8N port | number | `5678` |
| `n8n_replicas` | N8N replicas | number | `1` |
| `n8n_storage_size` | N8N storage size | string | `10Gi` |
| `enable_demo_data_import` | Enable demo import | bool | `true` |

### Ollama Configuration

| Variable | Description | Type | Default |
|----------|-------------|------|---------|
| `ollama_profile` | Profile: cpu, gpu-nvidia, gpu-amd | string | `cpu` |
| `ollama_image` | Ollama image | string | `ollama/ollama:latest` |
| `ollama_port` | Ollama port | number | `11434` |
| `ollama_storage_size` | Ollama storage size | string | `20Gi` |
| `ollama_model` | Model to pull | string | `llama3.2` |

### Qdrant Configuration

| Variable | Description | Type | Default |
|----------|-------------|------|---------|
| `qdrant_image` | Qdrant image | string | `qdrant/qdrant:latest` |
| `qdrant_port` | Qdrant port | number | `6333` |
| `qdrant_storage_size` | Qdrant storage size | string | `10Gi` |

## GPU Support

### NVIDIA GPU (GPU-NVIDIA)

For NVIDIA GPU support, ensure:

1. Your EKS cluster has GPU nodes with NVIDIA drivers installed
2. NVIDIA device plugin is deployed on the cluster:

```bash
kubectl apply -f https://raw.githubusercontent.com/NVIDIA/k8s-device-plugin/v0.13.0/nvidia-device-plugin.yml
```

Then deploy with:

```hcl
ollama_profile = "gpu-nvidia"
```

### AMD GPU (GPU-AMD)

For AMD GPU support:

1. Your cluster must have AMD GPU nodes
2. Device IDs `/dev/kfd` and `/dev/dri` must be available
3. ROCm runtime must be installed on nodes

Deploy with:

```hcl
ollama_profile = "gpu-amd"
```

### CPU Only (Default)

```hcl
ollama_profile = "cpu"
```

## Outputs

The module provides several useful outputs:

```bash
# Get all outputs
terraform output

# Get specific output
terraform output n8n_service_endpoint
terraform output namespace
terraform output postgres_service_endpoint
```

### Available Outputs

- `namespace`: Kubernetes namespace
- `n8n_service_name`: N8N service name
- `n8n_service_endpoint`: N8N internal endpoint
- `postgres_service_name`: PostgreSQL service name
- `postgres_service_endpoint`: PostgreSQL endpoint
- `ollama_service_endpoint`: Ollama endpoint
- `qdrant_service_endpoint`: Qdrant endpoint
- `ollama_profile`: Active Ollama profile
- `storage_class_name`: EBS storage class

## Resource Limits

Default resource requests and limits can be customized via the `resource_limits` variable:

```hcl
resource_limits = {
  n8n_cpu       = "1000m"
  n8n_memory    = "1Gi"
  postgres_cpu  = "500m"
  postgres_mem  = "512Mi"
  ollama_cpu    = "2000m"
  ollama_memory = "4Gi"
  qdrant_cpu    = "500m"
  qdrant_memory = "1Gi"
}
```

## TODO: Demo Data Configuration

The module includes a Job that imports demo credentials and workflows. To customize the demo data:

1. Mount your demo data into the N8N import container
2. Update the `demo_data_path` variable
3. Ensure your demo data follows N8N import format

## Troubleshooting

### Pods not starting

```bash
# Check pod events
kubectl describe pod -n n8n <pod-name>

# Check logs
kubectl logs -n n8n <pod-name>
```

### Database connection errors

```bash
# Verify PostgreSQL is running
kubectl get pods -n n8n -l component=postgres

# Test database connectivity
kubectl exec -it -n n8n <postgres-pod> -- psql -U n8n -d n8n
```

### Storage issues

```bash
# Check PVCs
kubectl get pvc -n n8n

# Describe PVC for events
kubectl describe pvc -n n8n <pvc-name>
```

## Cleanup

```bash
# Destroy all resources
terraform destroy

# Or just destroy specific module
terraform destroy -target 'module.n8n'
```

## Differences from Docker Compose

| Aspect | Docker Compose | Kubernetes |
|--------|--|--|
| Networking | Bridge network | Service DNS |
| Storage | Local volumes | PersistentVolumeClaims (EBS) |
| Secrets | .env file | Kubernetes Secrets |
| Configuration | Environment variables | ConfigMaps + Secrets |
| High Availability | Single container | Multiple replicas (can scale) |
| Updates | Manual restart | Rolling deployment |
| Monitoring | Container logs | kubectl, Pod events |

## Next Steps

1. **Add Ingress**: Create an Ingress resource for external access
2. **Add HPA**: Scale N8N based on metrics
3. **Add monitoring**: Deploy Prometheus + Grafana
4. **Add backup**: Implement database backups
5. **Add CI/CD**: Integrate with your deployment pipeline

## Support

For issues or questions:
1. Check Kubernetes events: `kubectl get events -n n8n`
2. Review pod logs: `kubectl logs -n n8n <pod-name>`
3. Verify Terraform state: `terraform state list`
4. Check AWS resources: AWS Console > EKS/EC2/RDS

## License

This Terraform module is provided as-is for converting Docker Compose deployments to Kubernetes.
