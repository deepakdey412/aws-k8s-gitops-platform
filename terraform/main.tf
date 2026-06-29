# ==============================================================================
# main.tf
# Entry point for the aws-k8s-gitops-platform Terraform project.
#
# Resources are intentionally split across dedicated files for readability:
#   vpc.tf              -> VPC + Internet Gateway
#   network.tf          -> Subnets, NAT Gateway, Route Tables
#   security-groups.tf  -> Jenkins / Master / Worker Security Groups
#   iam.tf               -> IAM Role + Instance Profile
#   ec2.tf               -> SSH Key Pair + 4 EC2 instances
#   outputs.tf           -> Outputs, including the generated Ansible inventory
#
# No resources are declared directly in this file.
# ==============================================================================

data "aws_availability_zones" "available" {
  state = "available"
}
