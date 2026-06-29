#!/usr/bin/env bash
# ==============================================================================
# setup-wsl-ansible.sh
# Complete setup script for Ansible on WSL2 (Ubuntu)
# 
# Usage (from WSL Ubuntu terminal):
#   chmod +x scripts/setup-wsl-ansible.sh
#   ./scripts/setup-wsl-ansible.sh
# ==============================================================================

set -euo pipefail

echo "======================================================================"
echo "Ansible Setup for WSL2 (Ubuntu)"
echo "======================================================================"
echo ""

# Color codes
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Update system packages
echo -e "${GREEN}Step 1: Updating system packages...${NC}"
sudo apt update && sudo apt upgrade -y

# Install required dependencies
echo -e "${GREEN}Step 2: Installing dependencies...${NC}"
sudo apt install -y \
    software-properties-common \
    python3-pip \
    python3-dev \
    libssl-dev \
    libffi-dev \
    git \
    curl \
    unzip

# Add Ansible PPA and install
echo -e "${GREEN}Step 3: Installing Ansible...${NC}"
sudo add-apt-repository --yes --update ppa:ansible/ansible
sudo apt install -y ansible

# Verify Ansible installation
echo ""
echo -e "${GREEN}✓ Ansible installed successfully!${NC}"
ansible --version
echo ""

# Install Python packages for AWS
echo -e "${GREEN}Step 4: Installing Python packages for AWS...${NC}"
pip3 install --user boto3 botocore

# Install AWS CLI
echo -e "${GREEN}Step 5: Installing AWS CLI...${NC}"
if ! command -v aws &> /dev/null; then
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awszip.zip"
    unzip -q awszip.zip
    sudo ./aws/install
    rm -rf aws awszip.zip
    echo -e "${GREEN}✓ AWS CLI installed${NC}"
else
    echo -e "${YELLOW}AWS CLI already installed${NC}"
fi

aws --version
echo ""

# Install kubectl
echo -e "${GREEN}Step 6: Installing kubectl...${NC}"
if ! command -v kubectl &> /dev/null; then
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    chmod +x kubectl
    sudo mv kubectl /usr/local/bin/
    echo -e "${GREEN}✓ kubectl installed${NC}"
else
    echo -e "${YELLOW}kubectl already installed${NC}"
fi

kubectl version --client
echo ""

# Install Terraform
echo -e "${GREEN}Step 7: Installing Terraform...${NC}"
if ! command -v terraform &> /dev/null; then
    wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
    sudo apt update && sudo apt install -y terraform
    echo -e "${GREEN}✓ Terraform installed${NC}"
else
    echo -e "${YELLOW}Terraform already installed${NC}"
fi

terraform version
echo ""

# Install Ansible collections
echo -e "${GREEN}Step 8: Installing Ansible Galaxy collections...${NC}"
if [ -f "ansible/requirements.yml" ]; then
    cd ansible
    ansible-galaxy collection install -r requirements.yml
    cd ..
    echo -e "${GREEN}✓ Ansible collections installed${NC}"
else
    echo -e "${YELLOW}Warning: ansible/requirements.yml not found. Run this later:${NC}"
    echo "  cd ansible && ansible-galaxy collection install -r requirements.yml"
fi

echo ""
echo "======================================================================"
echo -e "${GREEN}✓ Setup Complete!${NC}"
echo "======================================================================"
echo ""
echo "Next steps:"
echo "1. Configure AWS credentials:"
echo "   aws configure"
echo ""
echo "2. Navigate to the project directory:"
echo "   cd /mnt/c/path/to/your/aws-k8s-gitops-platform"
echo ""
echo "3. Deploy infrastructure:"
echo "   cd terraform"
echo "   terraform init"
echo "   terraform apply"
echo ""
echo "4. Run Ansible playbooks:"
echo "   cd ../ansible"
echo "   ansible-playbook playbooks/site.yml"
echo ""
