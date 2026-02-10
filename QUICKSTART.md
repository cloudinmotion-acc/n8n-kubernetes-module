# Getting Started: Quick Setup Guide

Get your N8N deployment on Kubernetes running in 5 minutes!

## Prerequisites

✅ **Verify you have:**
- AWS account with an EKS cluster
- `kubectl` installed and configured
- `terraform` installed (>= 1.0)
- AWS credentials configured

```bash
# Verify prerequisites
aws sts get-caller-identity
kubectl cluster-info
terraform version
```

## 5-Minute Setup

### Step 1: Navigate to Examples (1 min)

```bash
cd terraform/n8n-kubernetes-module/examples
```

### Step 2: Generate Secrets (1 min)

```bash
# Generate secure secrets
export POSTGRES_PASS=$(openssl rand -base64 32)
export N8N_ENC_KEY=$(openssl rand -base64 32)
export N8N_JWT=$(openssl rand -base64 32)

# Create terraform.tfvars
cat > terraform.tfvars << EOF
postgres_password   = "$POSTGRES_PASS"
n8n_encryption_key  = "$N8N_ENC_KEY"
n8n_jwt_secret      = "$N8N_JWT"
EOF

echo "✓ Secrets configured"
```

### Step 3: Update Configuration (1 min)

Edit `basic.tf` and set your EKS cluster name:

```bash
# Find your cluster name
aws eks list-clusters --query 'clusters[0]'

# Edit and update the cluster name
nano basic.tf
# OR
sed -i 's/my-eks-cluster/YOUR-CLUSTER-NAME/g' basic.tf
```

### Step 4: Deploy (2 min)

```bash
# Initialize
terraform init

# Review plan (optional)
terraform plan

# Deploy!
terraform apply -auto-approve
```

✅ **Done!** Your N8N is deploying...

## Access Your Deployment

### Option 1: Port Forward (Quickest)

```bash
# In your terminal
kubectl port-forward -n n8n svc/n8n 5678:5678 &

# Open browser
open http://localhost:5678
# Or
curl http://localhost:5678
```

### Option 2: Get Service IP

```bash
# Check if service has external IP
kubectl get svc -n n8n n8n

# If it shows an external IP/hostname
kubectl get svc -n n8n n8n -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

### Option 3: Service Endpoint

```bash
# Get the internal cluster endpoint
kubectl get svc -n n8n n8n -o jsonpath='{.spec.clusterIP}'

# From pods inside cluster
N8N_SERVICE="http://n8n.n8n.svc.cluster.local:5678"
```

## Verify Deployment

```bash
# Check all pods are running
kubectl get pods -n n8n

# Expected output (all should show Running/Completed):
# NAME                              READY   STATUS    RESTARTS   AGE
# n8n-xxxxxxxx-xxxxx                1/1     Running   0          2m
# n8n-postgres-0                    1/1     Running   0          2m
# n8n-qdrant-xxxxxxxx-xxxxx         1/1     Running   0          2m
# n8n-ollama-xxxxxxxx-xxxxx         1/1     Running   0          2m
# n8n-import                        0/1     Completed 0          2m

# Check logs
kubectl logs -n n8n -l app=n8n

# Check database
kubectl exec -it -n n8n n8n-postgres-0 -c postgres -- \
  psql -U n8n -d n8n -c "SELECT COUNT(*) FROM information_schema.tables;"
```

## Common Commands

```bash
# View all resources
kubectl get all -n n8n

# Check service endpoints
kubectl get endpoints -n n8n

# Watch deployment rollout
kubectl rollout status deployment/n8n -n n8n

# View pod events
kubectl describe pod -n n8n -l app=n8n

# Stream logs
kubectl logs -n n8n -l app=n8n -f

# Check resource usage
kubectl top pods -n n8n

# Execute command in pod
kubectl exec -it -n n8n <pod-name> -- /bin/bash
```

## Scale Up (Optional)

For high availability with multiple replicas:

```bash
# Edit basic.tf and add:
# n8n_replicas = 2

# Or apply directly
terraform apply -auto-approve -var='n8n_replicas=2'

# Watch rollout
kubectl rollout status deployment/n8n -n n8n
```

## Cleanup

```bash
# Destroy all resources
terraform destroy

# Confirm: type 'yes'

# Verify cleanup
kubectl get all -n n8n

# Delete namespace (optional)
kubectl delete namespace n8n
```

## Cluster Access Configuration

### Verify kubectl Access

```bash
# Test cluster connection
kubectl auth can-i get pods -n n8n

# If denied, update kubeconfig
aws eks update-kubeconfig \
  --name YOUR-CLUSTER-NAME \
  --region us-east-1 \
  --role-arn arn:aws:iam::ACCOUNT-ID:role/ROLE-NAME
```

### Switch Context

```bash
# List contexts
kubectl config get-contexts

# Switch to your cluster
kubectl config use-context <cluster-context-name>

# Current context
kubectl config current-context
```

## GPU Support (Optional)

For GPU-accelerated Ollama:

```bash
# Check if your nodes have GPU
kubectl get nodes -L nvidia.com/gpu

# If not, this step is not possible on your current cluster

# Enable GPU in configuration
cat > terraform.tfvars << EOF
postgres_password   = "$POSTGRES_PASS"
n8n_encryption_key  = "$N8N_ENC_KEY"
n8n_jwt_secret      = "$N8N_JWT"
EOF

# Edit production-gpu.tf and update cluster name
sed -i 's/my-eks-cluster/YOUR-CLUSTER-NAME/g' production-gpu.tf

# Deploy with GPU support
terraform init
terraform apply -auto-approve -f production-gpu.tf
```

## Troubleshooting

### Pod Stuck in Pending

```bash
# Check why
kubectl describe pod -n n8n <pod-name>

# Usually: insufficient resources or node selector mismatch
# Check node resources
kubectl top nodes

# Check node taints
kubectl describe node <node-name>
```

### Database Connection Failed

```bash
# Verify PostgreSQL is running
kubectl get pods -n n8n -l component=postgres

# Check logs
kubectl logs -n n8n n8n-postgres-0 -c postgres

# Test connection
kubectl run -it --rm debug --image=postgres:16 --restart=Never -n n8n -- \
  psql -h n8n-postgres -U n8n -d n8n -c "SELECT 1;"
```

### Can't Access from Browser

```bash
# Verify port-forward is running
ps aux | grep port-forward

# Kill and restart
pkill -f port-forward
kubectl port-forward -n n8n svc/n8n 5678:5678 &

# Try accessing again
curl http://localhost:5678
```

### Out of Disk Space

```bash
# Check PVC usage
kubectl exec -it -n n8n n8n-postgres-0 -c postgres -- \
  df -h /var/lib/postgresql/data

# Scale up storage (requires new PVC)
# Edit basic.tf postgres_storage_size
# Re-run terraform apply
```

## Next Steps

1. **Configure Ingress**: For external HTTPS access
2. **Setup Backups**: Automated database backups
3. **Add Monitoring**: Prometheus + Grafana
4. **Security**: Network policies, RBAC
5. **Auto-scaling**: Configure HPA for load-based scaling

## Documentation

- **Full README**: Read [../README.md](../README.md)
- **Migration Guide**: See [../MIGRATION.md](../MIGRATION.md)
- **Example Details**: Check [./README.md](./README.md)

## Support

For detailed troubleshooting, see [../README.md#troubleshooting](../README.md#troubleshooting)

---

**You're all set! Start using N8N on your EKS cluster.** 🚀
