locals {
  # Common labels
  common_labels = merge(
    var.platform_output.tags
  )

  # Service names
  postgres_service_name = "${var.deployment_name}-postgres"
  n8n_service_name      = var.deployment_name
  ollama_service_name   = "${var.deployment_name}-ollama"
  qdrant_service_name   = "${var.deployment_name}-qdrant"

  # Deployment names
  n8n_deployment_name       = var.deployment_name
  n8n_import_job_name       = "${var.deployment_name}-import"
  postgres_statefulset_name = "${var.deployment_name}-postgres"
  ollama_deployment_name    = "${var.deployment_name}-ollama"
  qdrant_deployment_name    = "${var.deployment_name}-qdrant"

  # PVC names
  postgres_pvc_name = "${var.deployment_name}-postgres-storage"
  n8n_pvc_name      = "${var.deployment_name}-storage"
  ollama_pvc_name   = "${var.deployment_name}-ollama-storage"
  qdrant_pvc_name   = "${var.deployment_name}-qdrant-storage"

  # ConfigMap names
  postgres_config_map = "${var.deployment_name}-postgres-config"
  n8n_config_map      = "${var.deployment_name}-config"

  # Secret names
  postgres_secret = "${var.deployment_name}-postgres-secret"
  n8n_secret      = "${var.deployment_name}-secret"

  # Determine Ollama image based on profile
  ollama_image = var.ollama_profile == "gpu-amd" ? var.ollama_image_rocm : var.ollama_image

  # Network policy labels
  network_demo = "${var.deployment_name}-demo"

  # Resource requests
  requests = {
    n8n = {
      cpu    = "100m"
      memory = "256Mi"
    }
    postgres = {
      cpu    = "100m"
      memory = "256Mi"
    }
    ollama = {
      cpu    = "500m"
      memory = "1Gi"
    }
    qdrant = {
      cpu    = "100m"
      memory = "256Mi"
    }
  }
}
