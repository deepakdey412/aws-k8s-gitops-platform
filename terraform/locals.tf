# ==============================================================================
# locals.tf
# Computed/derived values used across multiple resource files.
# ==============================================================================

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }

  # Whether to generate a brand-new SSH key pair (true) or import an existing
  # public key supplied by the user (false).
  generate_key_pair = var.public_key_path == ""
}
