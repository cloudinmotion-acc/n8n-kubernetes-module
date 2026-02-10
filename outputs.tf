output "n8n_output" {
  description = "N8N output component asset for external consumption"
  value = {
    namespace                 = kubernetes_namespace_v1.n8n.metadata[0].name
    n8n_service_name          = kubernetes_service_v1.n8n.metadata[0].name
    n8n_service_endpoint      = "${kubernetes_service_v1.n8n.metadata[0].name}.${kubernetes_namespace_v1.n8n.metadata[0].name}.svc.cluster.local:${var.n8n_port}"
    n8n_service_port          = var.n8n_port
    postgres_service_name     = kubernetes_service_v1.postgres.metadata[0].name
    postgres_service_endpoint = "${kubernetes_service_v1.postgres.metadata[0].name}.${kubernetes_namespace_v1.n8n.metadata[0].name}.svc.cluster.local:5432"
    postgres_database         = var.postgres_db
    postgres_user             = var.postgres_user
    ollama_service_name       = kubernetes_service_v1.ollama.metadata[0].name
    ollama_service_endpoint   = "${kubernetes_service_v1.ollama.metadata[0].name}.${kubernetes_namespace_v1.n8n.metadata[0].name}.svc.cluster.local:${var.ollama_port}"
    ollama_profile            = var.ollama_profile
    qdrant_service_name       = kubernetes_service_v1.qdrant.metadata[0].name
    qdrant_service_endpoint   = "${kubernetes_service_v1.qdrant.metadata[0].name}.${kubernetes_namespace_v1.n8n.metadata[0].name}.svc.cluster.local:${var.qdrant_port}"
    storage_class_name        = kubernetes_storage_class_v1.standard.metadata[0].name
    n8n_deployment_name       = kubernetes_deployment_v1.n8n.metadata[0].name
  }
  sensitive = true
}

output "mpp_report" {
  description = "This is the string key-value map containing properties presented to the user for consuming this component."
  value = {
    namespace                 = kubernetes_namespace_v1.n8n.metadata[0].name
    n8n_service_name          = kubernetes_service_v1.n8n.metadata[0].name
    n8n_service_endpoint      = "${kubernetes_service_v1.n8n.metadata[0].name}.${kubernetes_namespace_v1.n8n.metadata[0].name}.svc.cluster.local:${var.n8n_port}"
    n8n_service_port          = var.n8n_port
    postgres_service_name     = kubernetes_service_v1.postgres.metadata[0].name
    postgres_service_endpoint = "${kubernetes_service_v1.postgres.metadata[0].name}.${kubernetes_namespace_v1.n8n.metadata[0].name}.svc.cluster.local:5432"
    postgres_database         = var.postgres_db
    postgres_user             = var.postgres_user
    ollama_service_name       = kubernetes_service_v1.ollama.metadata[0].name
    ollama_service_endpoint   = "${kubernetes_service_v1.ollama.metadata[0].name}.${kubernetes_namespace_v1.n8n.metadata[0].name}.svc.cluster.local:${var.ollama_port}"
    ollama_profile            = var.ollama_profile
    qdrant_service_name       = kubernetes_service_v1.qdrant.metadata[0].name
    qdrant_service_endpoint   = "${kubernetes_service_v1.qdrant.metadata[0].name}.${kubernetes_namespace_v1.n8n.metadata[0].name}.svc.cluster.local:${var.qdrant_port}"
    storage_class_name        = kubernetes_storage_class_v1.standard.metadata[0].name
    n8n_deployment_name       = kubernetes_deployment_v1.n8n.metadata[0].name
  }
  sensitive = true
}