#!/usr/bin/env bash
# ==============================================================================
# scripts/destroy.sh
# Safety-confirmed wrapper around 'terraform destroy' that prompts for
# confirmation and provides clear warnings about the destructive action.
#
# Usage:
#   ./scripts/destroy.sh
#
# This script will:
# 1. Display a warning about the irreversible destruction
# 2. Prompt for manual confirmation (type 'yes' to proceed)
# 3. Run 'terraform destroy' in the terraform/ directory
# ==============================================================================

set -euo pipefail

# Color codes for output
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

TERRAFORM_DIR="terraform"

echo ""
echo "======================================================================"
echo -e "${RED}WARNING: DESTRUCTIVE OPERATION${NC}"
echo "======================================================================"
echo ""
echo "This script will PERMANENTLY DESTROY all AWS infrastructure created"
echo "by this project, including:"
echo ""
echo "  • VPC and all associated networking (subnets, IGW, NAT Gateway)"
echo "  • Security groups and network ACLs"
echo "  • 4x EC2 instances (jenkins-server, k8s-master, k8s-worker-1, k8s-worker-2)"
echo "  • EBS volumes attached to EC2 instances"
echo "  • Elastic IP addresses"
echo "  • SSH key pairs"
echo "  • ALL DATA on the EC2 instances (including Jenkins jobs, Kubernetes resources)"
echo ""
echo -e "${YELLOW}This action CANNOT be undone.${NC}"
echo ""
echo "If you have any important data (Jenkins configurations, Kubernetes"
echo "manifests, Argo CD applications, etc.), back it up NOW before proceeding."
echo ""
echo "======================================================================"
echo ""

# Prompt for confirmation
read -rp "Are you absolutely sure you want to destroy all infrastructure? (type 'yes' to confirm): " CONFIRMATION

if [ "$CONFIRMATION" != "yes" ]; then
    echo ""
    echo -e "${GREEN}Aborted. No resources were destroyed.${NC}"
    echo ""
    exit 0
fi

echo ""
echo "======================================================================"
echo "Proceeding with Terraform destroy..."
echo "======================================================================"
echo ""

# Change to Terraform directory
if [ ! -d "$TERRAFORM_DIR" ]; then
    echo -e "${RED}ERROR: Terraform directory not found at $TERRAFORM_DIR${NC}"
    exit 1
fi

cd "$TERRAFORM_DIR"

# Check if Terraform is initialized
if [ ! -d ".terraform" ]; then
    echo -e "${YELLOW}Terraform not initialized. Running 'terraform init' first...${NC}"
    terraform init
    echo ""
fi

# Run terraform destroy
echo "Running 'terraform destroy -auto-approve'..."
echo ""

if terraform destroy -auto-approve; then
    echo ""
    echo "======================================================================"
    echo -e "${GREEN}✓ Infrastructure destroyed successfully${NC}"
    echo "======================================================================"
    echo ""
    echo "All AWS resources have been removed."
    echo ""
    echo "Cost reminder: You will no longer be charged for:"
    echo "  • NAT Gateway (~\$0.045/hour)"
    echo "  • 4x t3.micro instances (~\$0.0104/hour each)"
    echo "  • Elastic IPs (if not attached)"
    echo "  • Data transfer costs"
    echo ""
    echo "Next steps:"
    echo "  • Verify in AWS Console that all resources are gone"
    echo "  • Check for any orphaned resources (EBS snapshots, CloudWatch logs, etc.)"
    echo "  • Remove local state files if no longer needed: rm -rf $TERRAFORM_DIR/.terraform $TERRAFORM_DIR/terraform.tfstate*"
    echo ""
else
    echo ""
    echo "======================================================================"
    echo -e "${RED}✗ Terraform destroy failed${NC}"
    echo "======================================================================"
    echo ""
    echo "Some resources may not have been destroyed. Check the error output above."
    echo ""
    echo "Common issues:"
    echo "  • Resources with dependencies still in use (e.g., ENIs attached to running instances)"
    echo "  • Insufficient IAM permissions to delete certain resources"
    echo "  • Resources were manually deleted outside Terraform"
    echo ""
    echo "Manual cleanup steps:"
    echo "  1. Review error messages above to identify stuck resources"
    echo "  2. Manually delete problematic resources in AWS Console"
    echo "  3. Re-run this script or 'terraform destroy' again"
    echo "  4. If state is corrupted, run 'terraform refresh' first"
    echo ""
    exit 1
fi
