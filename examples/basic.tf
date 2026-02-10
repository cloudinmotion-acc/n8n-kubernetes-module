# Basic Example: Deploy N8N with default settings on your existing EKS cluster
# This example shows the minimal configuration needed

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
  region = "us-east-1"
}

# Get your existing EKS cluster details
data "aws_eks_cluster" "main" {
  name = "my-eks-cluster"  # Change this to your cluster name
}

data "aws_eks_cluster_auth" "main" {
  name = "my-eks-cluster"
}

provider "kubernetes" {
  host                   = data.aws_eks_cluster.main.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.main.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.main.token
}

# Deploy the N8N module
module "n8n" {
  source = "../"  # Path to the module

  # Required: Provide sensitive credentials
  postgres_password   = var.postgres_password
  n8n_encryption_key  = var.n8n_encryption_key
  n8n_jwt_secret      = var.n8n_jwt_secret
}

output "n8n_endpoint" {
  value       = module.n8n.n8n_service_endpoint
  description = "N8N service endpoint within cluster"
}

output "namespace" {
  value       = module.n8n.namespace
  description = "Kubernetes namespace"
}
