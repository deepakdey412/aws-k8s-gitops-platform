# ==============================================================================
# providers.tf
# Configures the AWS provider for the aws-k8s-gitops-platform project.
# ==============================================================================

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}
