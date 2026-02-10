variable "namespace" {
  description = "Kubernetes namespace for n8n deployment"
  type        = string
  default     = "n8n-new"
}

variable "deployment_name" {
  description = "Base name for all resources"
  type        = string
  default     = "n8n"
}

# Database Configuration
variable "postgres_user" {
  description = "PostgreSQL username"
  type        = string
  default     = "n8n"
  sensitive   = true
}

variable "postgres_password" {
  description = "PostgreSQL password"
  type        = string
  sensitive   = true
}

variable "postgres_db" {
  description = "PostgreSQL database name"
  type        = string
  default     = "n8n"
}

variable "postgres_image" {
  description = "PostgreSQL Docker image"
  type        = string
  default     = "postgres:16-alpine"
}

variable "postgres_storage_size" {
  description = "PostgreSQL storage size"
  type        = string
  default     = "10Gi"
}

# N8N Configuration
variable "n8n_image" {
  description = "N8N Docker image"
  type        = string
  default     = "n8nio/n8n:latest"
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

variable "n8n_storage_size" {
  description = "N8N storage size"
  type        = string
  default     = "10Gi"
}

variable "n8n_port" {
  description = "N8N service port"
  type        = number
  default     = 5678
}

variable "n8n_replicas" {
  description = "Number of N8N replicas"
  type        = number
  default     = 1
}

# Ollama Configuration
variable "ollama_profile" {
  description = "Ollama deployment profile: cpu, gpu-nvidia, or gpu-amd"
  type        = string
  default     = "cpu"
  validation {
    condition     = contains(["cpu", "gpu-nvidia", "gpu-amd"], var.ollama_profile)
    error_message = "ollama_profile must be cpu, gpu-nvidia, or gpu-amd"
  }
}

variable "ollama_image" {
  description = "Ollama Docker image"
  type        = string
  default     = "ollama/ollama:latest"
}

variable "ollama_image_rocm" {
  description = "Ollama Docker image for AMD GPU"
  type        = string
  default     = "ollama/ollama:rocm"
}

variable "ollama_host" {
  description = "Ollama host address"
  type        = string
  default     = "ollama:11434"
}

variable "ollama_port" {
  description = "Ollama service port"
  type        = number
  default     = 11434
}

variable "ollama_storage_size" {
  description = "Ollama storage size"
  type        = string
  default     = "20Gi"
}

variable "ollama_model" {
  description = "Model to pull for Ollama"
  type        = string
  default     = "llama3.2"
}

# Qdrant Configuration
variable "qdrant_image" {
  description = "Qdrant Docker image"
  type        = string
  default     = "qdrant/qdrant:latest"
}

variable "qdrant_port" {
  description = "Qdrant service port"
  type        = number
  default     = 6333
}

variable "qdrant_storage_size" {
  description = "Qdrant storage size"
  type        = string
  default     = "10Gi"
}

# Demo Data
variable "enable_demo_data_import" {
  description = "Enable import of demo workflows and credentials"
  type        = bool
  default     = true
}

variable "demo_data_path" {
  description = "Path to demo data in the container"
  type        = string
  default     = "/demo-data"
}

# Service Configuration
variable "service_type" {
  description = "Kubernetes service type for N8N"
  type        = string
  default     = "LoadBalancer"
  validation {
    condition     = contains(["ClusterIP", "NodePort", "LoadBalancer"], var.service_type)
    error_message = "service_type must be ClusterIP, NodePort, or LoadBalancer"
  }
}

# Resource limits
variable "resource_limits" {
  description = "Resource limits for containers"
  type = object({
    n8n_cpu       = string
    n8n_memory    = string
    postgres_cpu  = string
    postgres_mem  = string
    ollama_cpu    = string
    ollama_memory = string
    qdrant_cpu    = string
    qdrant_memory = string
  })
  default = {
    n8n_cpu       = "1000m"
    n8n_memory    = "1Gi"
    postgres_cpu  = "500m"
    postgres_mem  = "512Mi"
    ollama_cpu    = "2000m"
    ollama_memory = "4Gi"
    qdrant_cpu    = "500m"
    qdrant_memory = "1Gi"
  }
}

variable "platform_output" {
  description = "UI-provided variables for myPlatform deployment"
  type = object({
    name             = string
    system_name      = string
    environment_type = string
    owner            = string
    tags             = map(string)
  })
}

variable "initialization_output" {
  description = "initialization output component asset"
  type = object({
    vpc_id          = string
    public_subnets  = list(string)
    private_subnets = list(string)
    kms_key_arn     = string
    ssh_key_name    = string
    region          = string
  })
  default = null
}

variable "bastion_host_output" {
  description = "bastion host output component asset"
  type = object({
    role_arn  = string
    role_name = string
  })
  default = null
}
