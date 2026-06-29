# ==============================================================================
# versions.tf
# Pins Terraform core and provider versions for reproducible builds.
# ==============================================================================

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
  }

  # Uncomment and configure for remote state in a real production environment.
  # backend "s3" {
  #   bucket         = "aws-k8s-gitops-platform-tfstate"
  #   key            = "global/terraform.tfstate"
  #   region         = "ap-south-1"
  #   dynamodb_table = "aws-k8s-gitops-platform-tflock"
  #   encrypt        = true
  # }
}
