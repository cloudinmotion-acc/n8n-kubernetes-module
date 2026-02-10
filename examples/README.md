# N8N Terraform Module Examples

This directory contains example configurations for deploying N8N on Kubernetes using Terraform.

## Directory Structure

```
examples/
├── README.md                  # This file
├── basic.tf                   # Minimal configuration example
├── production-gpu.tf          # Production with GPU support
├── variables.tf               # Variable definitions
└── terraform.tfvars.example   # Example variables file
```

## Quick Start

### 1. Choose Your Deployment Type

Choose which example fits your needs:

- **basic.tf**: Simple CPU-only deployment for development/testing
- **production-gpu.tf**: Production-grade deployment with NVIDIA GPU support

### 2. Set Up Your Environment

```bash
# Navigate to examples directory
cd terraform/n8n-kubernetes-module/examples

# Copy the variables template
cp terraform.tfvars.example terraform.tfvars

# Edit with your secure values
nano terraform.tfvars
```

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Review and Deploy

```bash
# Review planned changes
terraform plan

# Deploy
terraform apply
```

## Example 1: Basic Deployment

For a simple deployment on your existing EKS cluster:

```bash
# Navigate to the examples directory
cd examples

# Initialize
terraform init

# Update EKS cluster name in basic.tf
# Update terraform.tfvars with your secrets

# Deploy
terraform apply -var-file=terraform.tfvars
```

After deployment, access N8N:

```bash
# Get the service endpoint
terraform output n8n_endpoint

# Port forward to access locally
kubectl port-forward -n n8n svc/n8n 5678:5678

# Open browser to http://localhost:5678
```

## Example 2: Production with GPU

For a production deployment with NVIDIA GPU support:

```bash
# Make sure your EKS cluster has GPU nodes with NVIDIA drivers

# Deploy NVIDIA device plugin (if not already installed)
kubectl apply -f https://raw.githubusercontent.com/NVIDIA/k8s-device-plugin/v0.13.0/nvidia-device-plugin.yml

# Use the production example
terraform init
terraform plan -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars
```

## Customization

### Using Basic Example with Custom Settings

Edit `basic.tf` to add customizations:

```hcl
module "n8n" {
  source = "../"

  postgres_password   = var.postgres_password
  n8n_encryption_key  = var.n8n_encryption_key
  n8n_jwt_secret      = var.n8n_jwt_secret

  # Add custom settings
  namespace            = "my-n8n"
  environment          = "staging"
  n8n_replicas         = 2
  postgres_storage_size = "30Gi"
  ollama_profile       = "cpu"  # or "gpu-nvidia", "gpu-amd"
}
```

### Generate Secrets Securely

```bash
# Generate secure random strings for secrets
openssl rand -base64 32 | tr -d '\n' | tee postgres_password.txt
openssl rand -base64 32 | tr -d '\n' | tee n8n_encryption_key.txt
openssl rand -base64 32 | tr -d '\n' | tee n8n_jwt_secret.txt
```

Then add to `terraform.tfvars`:

```hcl
postgres_password   = "$(cat postgres_password.txt)"
n8n_encryption_key  = "$(cat n8n_encryption_key.txt)"
n8n_jwt_secret      = "$(cat n8n_jwt_secret.txt)"
```

### Accessing N8N

#### If using LoadBalancer:

```bash
# Get the LoadBalancer hostname/IP
kubectl get svc -n n8n n8n

# Access via browser or curl
curl http://<EXTERNAL-IP>:5678
```

#### If using ClusterIP (default):

```bash
# Port forward
kubectl port-forward -n n8n svc/n8n 5678:5678

# In another terminal
curl http://localhost:5678
```

### Monitoring

```bash
# Check deployment status
kubectl get deployments -n n8n

# View logs
kubectl logs -n n8n -l app=n8n -f

# Check resource usage
kubectl top pods -n n8n

# Describe deployment events
kubectl describe deployment -n n8n n8n
```

### Scaling

```bash
# Scale N8N horizontally (only for basic.tf multiple replicas)
kubectl scale deployment -n n8n n8n --replicas=3

# Check the deployment
kubectl get deployment -n n8n n8n
```

### Cleanup

```bash
# Destroy all resources
terraform destroy

# Confirm by typing 'yes'
```

## Environment-Specific Deployments

### Development

```bash
# Use basic.tf with defaults
terraform apply -var-file=terraform.tfvars
```

### Staging

Modify `production-gpu.tf`:

```hcl
environment = "staging"
n8n_replicas = 1
ollama_profile = "cpu"  # Save costs
```

```bash
terraform apply -var-file=terraform.tfvars
```

### Production

Use `production-gpu.tf` as-is with:

```hcl
environment = "production"
n8n_replicas = 2
ollama_profile = "gpu-nvidia"  # Use GPU for performance
```

```bash
terraform apply -var-file=terraform.tfvars
```

## Troubleshooting

### Pods failing to start

```bash
# Check pod events
kubectl describe pod -n n8n -l app=n8n

# Check logs
kubectl logs -n n8n -l app=n8n

# Check node resources
kubectl top nodes
```

### GPU not available

```bash
# Check GPU availability
kubectl get nodes -L nvidia.com/gpu

# Check NVIDIA device plugin
kubectl get pods -n kube-system -l app=nvidia-device-plugin

# If missing, install it
kubectl apply -f https://raw.githubusercontent.com/NVIDIA/k8s-device-plugin/v0.13.0/nvidia-device-plugin.yml
```

### Database connection issues

```bash
# Test PostgreSQL connectivity
kubectl run -it --rm debug --image=postgres:16 --restart=Never -n n8n -- \
  psql -h n8n-postgres postgresql://n8n@n8n-postgres/n8n \
  -c "SELECT 1;"
```

### Storage mount failures

```bash
# Check PVCs
kubectl get pvc -n n8n

# Describe PVC for events
kubectl describe pvc -n n8n n8n-storage

# Check StorageClass
kubectl get storageclass
kubectl describe sc n8n-storage-class
```

## Next Steps

1. **Add Ingress**: Create ingress for external access
2. **Setup Monitoring**: Add Prometheus/Grafana
3. **Database Backups**: Configure automated backups
4. **CI/CD Integration**: Deploy from your pipeline
5. **Multi-Cluster**: Deploy to multiple clusters

## Additional Resources

- [N8N Documentation](https://docs.n8n.io/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Terraform Kubernetes Provider](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs)

## Support

For issues, check:

1. Kubernetes events: `kubectl get events -n n8n`
2. Pod logs: `kubectl logs -n n8n <pod-name>`
3. Terraform state: `terraform state list`
4. AWS resources: AWS Console > EKS

## License

This example is provided as-is for demonstration purposes.
