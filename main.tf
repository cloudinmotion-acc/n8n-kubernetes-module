# Create namespace
resource "kubernetes_namespace_v1" "n8n" {
  metadata {
    name = var.namespace
    labels = merge(
      local.common_labels,
      {
        name = var.namespace
      }
    )
  }

  depends_on = [
    kubernetes_storage_class_v1.standard
  ]
}


# Storage Class
resource "kubernetes_storage_class_v1" "standard" {
  metadata {
    name = "${var.deployment_name}-storage-class"
  }
  storage_provisioner = "ebs.csi.aws.com"
  parameters = {
    type       = "gp3"
    iops       = "3000"
    throughput = "125"
    encrypted  = "true"
  }
  reclaim_policy      = "Delete"
    volume_binding_mode = "Immediate"
}

# Secrets for sensitive data
resource "kubernetes_secret_v1" "postgres" {
  metadata {
    name      = local.postgres_secret
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  type = "Opaque"

  data = {
    username = base64encode(var.postgres_user)
    password = base64encode(var.postgres_password)
    database = base64encode(var.postgres_db)
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

resource "kubernetes_secret_v1" "n8n" {
  metadata {
    name      = local.n8n_secret
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  type = "Opaque"

  data = {
    encryption_key = base64encode(var.n8n_encryption_key)
    jwt_secret     = base64encode(var.n8n_jwt_secret)
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

# ConfigMaps
resource "kubernetes_config_map_v1" "n8n_env" {
  metadata {
    name      = local.n8n_config_map
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  data = {
    DB_TYPE                     = "postgresdb"
    DB_POSTGRESDB_HOST          = local.postgres_service_name
    DB_POSTGRESDB_PORT          = "5432"
    N8N_DIAGNOSTICS_ENABLED     = "false"
    N8N_PERSONALIZATION_ENABLED = "false"
    OLLAMA_HOST                 = var.ollama_host
    DEMO_DATA_PATH              = var.demo_data_path
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

# ============================================
# PostgreSQL StatefulSet
# ============================================

resource "kubernetes_persistent_volume_claim_v1" "postgres" {
  metadata {
    name      = local.postgres_pvc_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = kubernetes_storage_class_v1.standard.metadata[0].name
    resources {
      requests = {
        storage = var.postgres_storage_size
      }
    }
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

resource "kubernetes_stateful_set_v1" "postgres" {
  metadata {
    name      = local.postgres_statefulset_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    service_name = local.postgres_service_name
    replicas     = 1

    selector {
      match_labels = merge(
        local.common_labels,
        {
          component = "postgres"
        }
      )
    }

    template {
      metadata {
        labels = merge(
          local.common_labels,
          {
            component = "postgres"
          }
        )
      }

      spec {
        container {
          name  = "postgres"
          image = var.postgres_image
          port {
            container_port = 5432
            name           = "postgresql"
          }

          env {
            name = "POSTGRES_USER"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.postgres.metadata[0].name
                key  = "username"
              }
            }
          }

          env {
            name = "POSTGRES_PASSWORD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.postgres.metadata[0].name
                key  = "password"
              }
            }
          }

          env {
            name = "POSTGRES_DB"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.postgres.metadata[0].name
                key  = "database"
              }
            }
          }

          env {
            name  = "PGDATA"
            value = "/var/lib/postgresql/data/pgdata"
          }

          resources {
            requests = {
              cpu    = local.requests.postgres.cpu
              memory = local.requests.postgres.memory
            }
            limits = {
              cpu    = var.resource_limits.postgres_cpu
              memory = var.resource_limits.postgres_mem
            }
          }

          liveness_probe {
            exec {
              command = ["pg_isready", "-h", "localhost", "-U", var.postgres_user, "-d", var.postgres_db]
            }
            initial_delay_seconds = 30
            period_seconds        = 10
          }

          readiness_probe {
            exec {
              command = ["pg_isready", "-h", "localhost", "-U", var.postgres_user, "-d", var.postgres_db]
            }
            initial_delay_seconds = 5
            period_seconds        = 5
          }

          volume_mount {
            name       = "postgres-storage"
            mount_path = "/var/lib/postgresql/data"
          }
        }

        termination_grace_period_seconds = 30
      }
    }

    volume_claim_template {
      metadata {
        name = "postgres-storage"
      }
      spec {
        access_modes       = ["ReadWriteOnce"]
        storage_class_name = kubernetes_storage_class_v1.standard.metadata[0].name
        resources {
          requests = {
            storage = var.postgres_storage_size
          }
        }
      }
    }
  }
  depends_on = [
    kubernetes_namespace_v1.n8n,
    kubernetes_secret_v1.postgres
  ]
}

resource "kubernetes_service_v1" "postgres" {
  metadata {
    name      = local.postgres_service_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    cluster_ip = "None"
    selector = merge(
      local.common_labels,
      {
        component = "postgres"
      }
    )

    port {
      port        = 5432
      target_port = 5432
      protocol    = "TCP"
      name        = "postgresql"
    }
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

# ============================================
# N8N Import Job
# ============================================

resource "kubernetes_job_v1" "n8n_import" {
  count = var.enable_demo_data_import ? 1 : 0

  metadata {
    name      = local.n8n_import_job_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    template {
      metadata {
        labels = merge(
          local.common_labels,
          {
            component = "n8n-import"
          }
        )
      }

      spec {
        restart_policy = "Never"

        init_container {
          name  = "wait-for-postgres"
          image = "busybox:1.35"
          command = [
            "sh",
            "-c",
            "until nc -z ${local.postgres_service_name} 5432; do echo waiting for postgres; sleep 2; done"
          ]
        }

        container {
          name  = "n8n-import"
          image = var.n8n_image

          env_from {
            config_map_ref {
              name = kubernetes_config_map_v1.n8n_env.metadata[0].name
            }
          }

          env_from {
            secret_ref {
              name = kubernetes_secret_v1.n8n.metadata[0].name
            }
          }

          env {
            name = "DB_POSTGRESDB_USER"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.postgres.metadata[0].name
                key  = "username"
              }
            }
          }

          env {
            name = "DB_POSTGRESDB_PASSWORD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.postgres.metadata[0].name
                key  = "password"
              }
            }
          }

          env {
            name = "N8N_ENCRYPTION_KEY"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.n8n.metadata[0].name
                key  = "encryption_key"
              }
            }
          }

          env {
            name = "N8N_USER_MANAGEMENT_JWT_SECRET"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.n8n.metadata[0].name
                key  = "jwt_secret"
              }
            }
          }

          command = ["/bin/sh"]
          args = [
            "-c",
            "if [ -z \"$(n8n list:workflow --onlyId)\" ]; then n8n import:credentials --separate --input=${var.demo_data_path}/credentials && n8n import:workflow --separate --input=${var.demo_data_path}/workflows; else echo 'Workflows exist, skipping import'; fi"
          ]

          resources {
            requests = {
              cpu    = local.requests.n8n.cpu
              memory = local.requests.n8n.memory
            }
            limits = {
              cpu    = var.resource_limits.n8n_cpu
              memory = var.resource_limits.n8n_memory
            }
          }
        }
      }
    }

    backoff_limit = 3
  }

  depends_on = [
    kubernetes_stateful_set_v1.postgres,
    kubernetes_service_v1.postgres
  ]

  wait_for_completion = true
}

# ============================================
# N8N Deployment
# ============================================

resource "kubernetes_persistent_volume_claim_v1" "n8n" {
  metadata {
    name      = local.n8n_pvc_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = kubernetes_storage_class_v1.standard.metadata[0].name
    resources {
      requests = {
        storage = var.n8n_storage_size
      }
    }
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

resource "kubernetes_deployment_v1" "n8n" {
  metadata {
    name      = local.n8n_deployment_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    replicas = var.n8n_replicas

    selector {
      match_labels = merge(
        local.common_labels,
        {
          component = "n8n"
        }
      )
    }

    template {
      metadata {
        labels = merge(
          local.common_labels,
          {
            component = "n8n"
          }
        )
      }

      spec {
        container {
          name  = "n8n"
          image = var.n8n_image

          port {
            container_port = var.n8n_port
            name           = "http"
          }

          env_from {
            config_map_ref {
              name = kubernetes_config_map_v1.n8n_env.metadata[0].name
            }
          }

          env_from {
            secret_ref {
              name = kubernetes_secret_v1.n8n.metadata[0].name
            }
          }

          env {
            name = "DB_POSTGRESDB_USER"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.postgres.metadata[0].name
                key  = "username"
              }
            }
          }

          env {
            name = "DB_POSTGRESDB_PASSWORD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.postgres.metadata[0].name
                key  = "password"
              }
            }
          }

          env {
            name = "N8N_ENCRYPTION_KEY"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.n8n.metadata[0].name
                key  = "encryption_key"
              }
            }
          }

          env {
            name = "N8N_USER_MANAGEMENT_JWT_SECRET"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.n8n.metadata[0].name
                key  = "jwt_secret"
              }
            }
          }

          resources {
            requests = {
              cpu    = local.requests.n8n.cpu
              memory = local.requests.n8n.memory
            }
            limits = {
              cpu    = var.resource_limits.n8n_cpu
              memory = var.resource_limits.n8n_memory
            }
          }

          liveness_probe {
            http_get {
              path = "/healthz"
              port = var.n8n_port
            }
            initial_delay_seconds = 60
            period_seconds        = 30
          }

          readiness_probe {
            http_get {
              path = "/healthz"
              port = var.n8n_port
            }
            initial_delay_seconds = 10
            period_seconds        = 10
          }

          volume_mount {
            name       = "n8n-storage"
            mount_path = "/home/node/.n8n"
          }

          volume_mount {
            name       = "demo-data"
            mount_path = var.demo_data_path
          }
        }

        volume {
          name = "demo-data"
          empty_dir {}
        }
          volume {
            name = "n8n-storage"
            persistent_volume_claim {
              claim_name = kubernetes_persistent_volume_claim_v1.n8n.metadata[0].name
            }
          }
      }
    }
  }

  depends_on = [
    kubernetes_stateful_set_v1.postgres,
    kubernetes_config_map_v1.n8n_env,
    kubernetes_secret_v1.n8n
  ]
}

resource "kubernetes_service_v1" "n8n" {
  metadata {
    name      = local.n8n_service_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    type = var.service_type

    selector = merge(
      local.common_labels,
      {
        component = "n8n"
      }
    )

    port {
      port        = var.n8n_port
      target_port = var.n8n_port
      protocol    = "TCP"
      name        = "http"
    }
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

# ============================================
# Ollama Deployment
# ============================================

resource "kubernetes_persistent_volume_claim_v1" "ollama" {
  metadata {
    name      = local.ollama_pvc_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = kubernetes_storage_class_v1.standard.metadata[0].name
    resources {
      requests = {
        storage = var.ollama_storage_size
      }
    }
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

resource "kubernetes_deployment_v1" "ollama" {
  metadata {
    name      = local.ollama_deployment_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    replicas = 1

    selector {
      match_labels = merge(
        local.common_labels,
        {
          component = "ollama"
        }
      )
    }

    template {
      metadata {
        labels = merge(
          local.common_labels,
          {
            component = "ollama"
          }
        )
      }

      spec {
        restart_policy = "Always"

        container {
          name  = "ollama"
          image = local.ollama_image

          port {
            container_port = var.ollama_port
            name           = "ollama"
          }

          env {
            name  = "OLLAMA_HOST"
            value = "0.0.0.0:${var.ollama_port}"
          }

          resources {
            requests = {
              cpu    = local.requests.ollama.cpu
              memory = local.requests.ollama.memory
            }
            limits = {
              cpu    = var.resource_limits.ollama_cpu
              memory = var.resource_limits.ollama_memory
            }
          }

          volume_mount {
            name       = "ollama-storage"
            mount_path = "/root/.ollama"
          }

          # GPU configuration
          dynamic "resources" {
            for_each = var.ollama_profile == "gpu-nvidia" ? [1] : []
            content {
              limits = {
                "nvidia.com/gpu" = "1"
              }
            }
          }
        }

        # Device mounts for AMD GPU
        dynamic "volume" {
          for_each = var.ollama_profile == "gpu-amd" ? [
            { name = "kfd", path = "/dev/kfd" },
            { name = "dri", path = "/dev/dri" }
          ] : []
          content {
            name = volume.value.name
            host_path {
              path = volume.value.path
            }
          }
        }

        volume {
          name = "ollama-storage"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.ollama.metadata[0].name
          }
        }
      }
    }
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

resource "kubernetes_service_v1" "ollama" {
  metadata {
    name      = local.ollama_service_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    type = "ClusterIP"

    selector = merge(
      local.common_labels,
      {
        component = "ollama"
      }
    )

    port {
      port        = var.ollama_port
      target_port = var.ollama_port
      protocol    = "TCP"
      name        = "ollama"
    }
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

# ============================================
# Qdrant Deployment
# ============================================

resource "kubernetes_persistent_volume_claim_v1" "qdrant" {
  metadata {
    name      = local.qdrant_pvc_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = kubernetes_storage_class_v1.standard.metadata[0].name
    resources {
      requests = {
        storage = var.qdrant_storage_size
      }
    }
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

resource "kubernetes_deployment_v1" "qdrant" {
  metadata {
    name      = local.qdrant_deployment_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    replicas = 1

    selector {
      match_labels = merge(
        local.common_labels,
        {
          component = "qdrant"
        }
      )
    }

    template {
      metadata {
        labels = merge(
          local.common_labels,
          {
            component = "qdrant"
          }
        )
      }

      spec {
        container {
          name  = "qdrant"
          image = var.qdrant_image

          port {
            container_port = var.qdrant_port
            name           = "qdrant"
          }

          resources {
            requests = {
              cpu    = local.requests.qdrant.cpu
              memory = local.requests.qdrant.memory
            }
            limits = {
              cpu    = var.resource_limits.qdrant_cpu
              memory = var.resource_limits.qdrant_memory
            }
          }

          volume_mount {
            name       = "qdrant-storage"
            mount_path = "/qdrant/storage"
          }

          liveness_probe {
            http_get {
              path = "/collections"
              port = var.qdrant_port
            }
            initial_delay_seconds = 60
            period_seconds        = 15
            timeout_seconds       = 5
          }

          readiness_probe {
            http_get {
              path = "/collections"
              port = var.qdrant_port
            }
            initial_delay_seconds = 20
            period_seconds        = 10
            timeout_seconds       = 5
          }
        }

        volume {
          name = "qdrant-storage"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.qdrant.metadata[0].name
          }
        }
      }
    }
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}

resource "kubernetes_service_v1" "qdrant" {
  metadata {
    name      = local.qdrant_service_name
    namespace = kubernetes_namespace_v1.n8n.metadata[0].name
    labels    = local.common_labels
  }

  spec {
    type = "ClusterIP"

    selector = merge(
      local.common_labels,
      {
        component = "qdrant"
      }
    )

    port {
      port        = var.qdrant_port
      target_port = var.qdrant_port
      protocol    = "TCP"
      name        = "qdrant"
    }
  }

  depends_on = [kubernetes_namespace_v1.n8n]
}
