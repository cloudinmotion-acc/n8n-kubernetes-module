# N8N Kubernetes Terraform Module - Complete Structure

## Module Overview

This Terraform module successfully converts your Docker Compose N8N deployment to a production-ready Kubernetes setup on AWS EKS.

## File Structure

```
n8n-kubernetes-module/
├── README.md                    # Main documentation
├── QUICKSTART.md               # 5-minute setup guide
├── MIGRATION.md                # Docker Compose to Kubernetes migration guide
├── locals.tf                   # Local values and configurations
├── variables.tf                # Input variables (all customizable)
├── main.tf                     # Core Kubernetes resources
├── outputs.tf                  # Output values
├── versions.tf                 # Provider requirements
└── examples/
    ├── README.md               # Examples documentation
    ├── basic.tf                # Minimal configuration example
    ├── production-gpu.tf       # Production with GPU support
    ├── variables.tf            # Shared variable definitions
    └── terraform.tfvars.example # Template for secrets
```

## What's Included

### Core Resources

✅ **Kubernetes Resources**
- Namespace for isolation
- Storage Class (AWS EBS gp3)
- Secrets for credentials
- ConfigMaps for environment configuration

✅ **PostgreSQL**
- StatefulSet for persistence
- Service for internal connectivity
- PersistentVolumeClaim with EBS storage
- Health checks (readiness/liveness probes)

✅ **N8N**
- Deployment with configurable replicas
- Service (LoadBalancer or ClusterIP)
- PersistentVolumeClaim for data
- Import Job for demo data
- Health checks and resource limits

✅ **Ollama (LLM Inference)**
- Deployment with GPU support (NVIDIA/AMD options)
- Service for internal connectivity
- PersistentVolumeClaim for models
- Automatic model pulling via Job
- Conditional GPU resource allocation

✅ **Qdrant (Vector Database)**
- Deployment for vector storage
- Service for internal connectivity
- PersistentVolumeClaim with EBS
- Health checks

### Features

✨ **Customizable**
- 30+ configurable variables
- Support for different deployment profiles
- Environment-specific settings
- Resource limit customization

✨ **Production-Ready**
- Resource requests and limits
- Liveness and readiness probes
- Rolling deployment strategy
- High availability options (multi-replica)

✨ **GPU Support**
- CPU-only (default)
- NVIDIA GPU support
- AMD GPU (ROCm) support
- Easy profile switching

✨ **Security**
- Sensitive data as Kubernetes Secrets
- Resource isolation via namespaces
- RBAC-ready structure
- Encrypted storage options

✨ **Documentation**
- Comprehensive README
- Quick start guide
- Migration guide from Docker Compose
- Real-world examples

## Key Advantages Over Docker Compose

| Feature | Docker Compose | Terraform Module |
|---------|---|---|
| **Multi-node** | ❌ Single host | ✅ Cluster-wide |
| **Scaling** | 🟡 Manual | ✅ Auto-scaling ready |
| **Storage** | Local volumes | ✅ Cloud-managed EBS |
| **High Availability** | ❌ No | ✅ Multi-replica support |
| **Update Strategy** | ❌ Restart | ✅ Rolling updates |
| **Resource Limits** | Limited | ✅ Full control |
| **Monitoring** | Basic | ✅ Prometheus-ready |
| **Infrastructure as Code** | YAML only | ✅ Full Terraform |
| **State Management** | None | ✅ Terraform state |
| **Reproducibility** | Depends on .env | ✅ Version controlled |

## Quick Start Summary

```bash
# 1. Navigate to examples
cd terraform/n8n-kubernetes-module/examples

# 2. Generate secrets
export POSTGRES_PASS=$(openssl rand -base64 32)
export N8N_ENC_KEY=$(openssl rand -base64 32)
export N8N_JWT=$(openssl rand -base64 32)

# 3. Create terraform.tfvars
cat > terraform.tfvars << EOF
postgres_password   = "$POSTGRES_PASS"
n8n_encryption_key  = "$N8N_ENC_KEY"
n8n_jwt_secret      = "$N8N_JWT"
EOF

# 4. Update your cluster name in basic.tf
sed -i 's/my-eks-cluster/YOUR-CLUSTER-NAME/g' basic.tf

# 5. Deploy
terraform init
terraform apply -auto-approve

# 6. Access N8N
kubectl port-forward -n n8n svc/n8n 5678:5678 &
# Open http://localhost:5678
```

## Variable Categories

### 1. **Credentials** (Required - Sensitive)
- `postgres_password` - Database password
- `n8n_encryption_key` - N8N encryption
- `n8n_jwt_secret` - JWT signing key

### 2. **Namespace & Environment**
- `namespace` - Kubernetes namespace (default: n8n)
- `environment` - Environment name (dev/staging/prod)
- `deployment_name` - Resource name prefix

### 3. **Database**
- `postgres_user` - DB username
- `postgres_db` - DB name
- `postgres_storage_size` - Storage allocation
- `postgres_image` - PostgreSQL version

### 4. **N8N**
- `n8n_image` - N8N version
- `n8n_port` - Service port
- `n8n_replicas` - Number of instances
- `n8n_storage_size` - Data storage
- `service_type` - LoadBalancer/ClusterIP/NodePort
- `enable_demo_data_import` - Auto-import demos

### 5. **Ollama**
- `ollama_profile` - cpu/gpu-nvidia/gpu-amd
- `ollama_image` - Ollama version
- `ollama_storage_size` - Model storage
- `ollama_model` - Model to pull

### 6. **Qdrant**
- `qdrant_image` - Qdrant version
- `qdrant_port` - Service port
- `qdrant_storage_size` - Storage allocation

### 7. **Resources**
- `resource_limits` - CPU/memory limits per service

## Output Values

The module provides:

```hcl
# Service endpoints
n8n_service_endpoint
postgres_service_endpoint
ollama_service_endpoint
qdrant_service_endpoint

# Configuration info
namespace
storage_class_name
ollama_profile
resource_labels

# Service names
n8n_service_name
postgres_service_name
ollama_service_name
qdrant_service_name

# Aggregated data
all_service_names
```

## Deployment Examples

### Basic (CPU-Only)
```bash
cd examples
terraform apply -var-file=terraform.tfvars -f basic.tf
```

### Production (GPU)
```bash
cd examples
terraform apply -var-file=terraform.tfvars -f production-gpu.tf
```

### Custom Configuration
```hcl
module "n8n" {
  source = "../"

  postgres_password   = var.postgres_password
  n8n_encryption_key  = var.n8n_encryption_key
  n8n_jwt_secret      = var.n8n_jwt_secret

  # Customize
  namespace       = "my-n8n"
  n8n_replicas    = 3        # High availability
  ollama_profile  = "gpu-nvidia"
  service_type    = "LoadBalancer"
}
```

## Security Best Practices

✅ **Implemented**
- Secrets stored in Kubernetes Secrets
- Resource isolation via namespaces
- ReadOnly root filesystems where possible
- Resource limits to prevent DoS
- Health checks for pod availability

🔧 **Recommended Add-ons**
- Network policies for traffic control
- Pod security policies
- RBAC roles and bindings
- Image scanning and registry authentication
- Sealed secrets or AWS Secrets Manager

## Scalability

The module supports:

- **Horizontal Scaling**: Increase `n8n_replicas` for load distribution
- **Vertical Scaling**: Adjust `resource_limits` for more powerful pods
- **Storage Scaling**: Increase PVC sizes for data growth
- **GPU Scaling**: Switch between CPU/GPU profiles

## Monitoring & Observability

The module integrates with:

- **Kubernetes**: kubectl logs, describe, top commands
- **Prometheus**: Ready for metric scraping
- **ELK Stack**: Logs exportable via FluentBit
- **AWS CloudWatch**: EKS monitoring integration

## Support & Documentation

### Files to Read

1. **[README.md](README.md)** - Full documentation
2. **[QUICKSTART.md](QUICKSTART.md)** - 5-minute setup
3. **[MIGRATION.md](MIGRATION.md)** - Docker Compose migration
4. **[examples/README.md](examples/README.md)** - Example details

### Useful Commands

```bash
# Explore module structure
ls -la /home/rhel/terraform/n8n-kubernetes-module/

# View module documentation
cat /home/rhel/terraform/n8n-kubernetes-module/README.md

# See examples
cat /home/rhel/terraform/n8n-kubernetes-module/examples/README.md

# Check variables
cat /home/rhel/terraform/n8n-kubernetes-module/variables.tf
```

## Next Steps

1. ✅ Review [QUICKSTART.md](QUICKSTART.md) for immediate deployment
2. ✅ Read [README.md](README.md) for detailed documentation
3. ✅ Check [examples/](examples/) for reference configurations
4. ✅ Use [MIGRATION.md](MIGRATION.md) if migrating from Docker Compose
5. ✅ Customize `variables.tf` for your environment
6. ✅ Deploy using `terraform apply`

## Troubleshooting

### Common Issues

1. **Pods not starting**
   - Check: `kubectl describe pod -n n8n <pod-name>`
   - See: [README.md#troubleshooting](README.md#troubleshooting)

2. **Database connection errors**
   - Check PostgreSQL: `kubectl exec -it -n n8n n8n-postgres-0 -- psql -U n8n -d n8n`

3. **GPU not available**
   - Verify: `kubectl get nodes -L nvidia.com/gpu`
   - Install plugin: `kubectl apply -f https://...nvidia-device-plugin.yml`

4. **Storage issues**
   - Check PVCs: `kubectl get pvc -n n8n`
   - Describe: `kubectl describe pvc -n n8n <pvc-name>`

## Module Statistics

- **Total Lines of Code**: ~2000+
- **Providers**: Kubernetes
- **Resources**: 25+ Kubernetes resources
- **Variables**: 30+ customizable inputs
- **Examples**: 2 complete deployment examples
- **Documentation**: 4 comprehensive guides

## Version Compatibility

- **Terraform**: >= 1.0
- **Kubernetes**: >= 1.20
- **AWS EKS**: >= 1.20
- **kubectl**: >= 1.20

## License

This Terraform module is provided as-is for production use.

---

**Ready to deploy?** Start with [QUICKSTART.md](QUICKSTART.md) 🚀
