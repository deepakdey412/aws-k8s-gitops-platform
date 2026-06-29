# Windows Setup Guide

This guide will help you set up and run the AWS Kubernetes GitOps Platform on Windows.

---

## Option 1: WSL2 (Recommended) ⭐

### Prerequisites
- Windows 10 version 2004+ or Windows 11
- Administrator access

### Step 1: Install WSL2

Open **PowerShell as Administrator** and run:

```powershell
# Install WSL2 with Ubuntu
wsl --install

# Restart your computer when prompted
```

After restart, Ubuntu will open automatically:
- Create a username (e.g., `yourname`)
- Create a password
- Confirm password

### Step 2: Run the Automated Setup Script

Open **Ubuntu** from the Start menu and run:

```bash
# Navigate to your project (Windows C: drive is at /mnt/c/)
cd /mnt/c/Users/YourUsername/path/to/aws-k8s-gitops-platform

# Make the setup script executable
chmod +x scripts/setup-wsl-ansible.sh

# Run the setup script
./scripts/setup-wsl-ansible.sh
```

This script will automatically install:
- ✅ Ansible
- ✅ AWS CLI
- ✅ kubectl
- ✅ Terraform
- ✅ All required Python packages
- ✅ Ansible Galaxy collections

### Step 3: Configure AWS Credentials

```bash
aws configure
# AWS Access Key ID: (paste your key)
# AWS Secret Access Key: (paste your secret)
# Default region name: ap-south-1
# Default output format: json
```

### Step 4: Deploy the Infrastructure

```bash
# Navigate to terraform directory
cd /mnt/c/Users/YourUsername/path/to/aws-k8s-gitops-platform/terraform

# Initialize and apply Terraform
terraform init
terraform validate
terraform apply
```

### Step 5: Run Ansible Playbooks

```bash
# Navigate to ansible directory
cd ../ansible

# Run the main deployment playbook
ansible-playbook playbooks/site.yml
```

---

## Option 2: Docker Desktop (Easiest)

### Prerequisites
- Docker Desktop for Windows installed

### Step 1: Install Docker Desktop

1. Download Docker Desktop: https://www.docker.com/products/docker-desktop/
2. Install and restart your computer
3. Start Docker Desktop

### Step 2: Run Terraform from PowerShell

```powershell
# Navigate to your project
cd C:\path\to\aws-k8s-gitops-platform\terraform

# Configure Terraform (copy example file)
Copy-Item terraform.tfvars.example terraform.tfvars

# Edit terraform.tfvars with your settings
notepad terraform.tfvars

# Download Terraform for Windows
# From: https://www.terraform.io/downloads
# Extract terraform.exe to C:\terraform\
# Add C:\terraform\ to your PATH

# Run Terraform
terraform init
terraform apply
```

### Step 3: Run Ansible in Docker Container

```powershell
# Navigate to project directory
cd C:\path\to\aws-k8s-gitops-platform

# Run Ansible container with AWS credentials
docker run -it --rm `
  -v ${PWD}:/work `
  -w /work `
  -e AWS_ACCESS_KEY_ID="your-access-key" `
  -e AWS_SECRET_ACCESS_KEY="your-secret-key" `
  -e AWS_DEFAULT_REGION="ap-south-1" `
  cytopia/ansible:latest `
  /bin/bash

# Inside the container:
cd ansible
ansible-galaxy collection install -r requirements.yml
ansible-playbook playbooks/site.yml
```

---

## Option 3: Python + pip (Native Windows)

### Step 1: Install Python

1. Download Python 3.11+: https://www.python.org/downloads/
2. During installation, **CHECK** "Add Python to PATH"
3. Install Python

### Step 2: Install Ansible

Open **PowerShell** or **Command Prompt**:

```powershell
# Install Ansible
pip install ansible

# Verify installation
ansible --version

# Install additional Python packages
pip install boto3 botocore
```

### Step 3: Install Ansible Collections

```powershell
cd C:\path\to\aws-k8s-gitops-platform\ansible

# Install required collections
ansible-galaxy collection install -r requirements.yml
```

### Step 4: Install Additional Tools

**AWS CLI:**
- Download: https://aws.amazon.com/cli/
- Install MSI package
- Configure: `aws configure`

**Terraform:**
- Download: https://www.terraform.io/downloads
- Extract to `C:\terraform\`
- Add `C:\terraform\` to PATH

**kubectl:**
- Download: https://kubernetes.io/docs/tasks/tools/install-kubectl-windows/
- Place in `C:\kubectl\`
- Add to PATH

### Step 5: Configure SSH for Windows

```powershell
# Install OpenSSH Client (if not installed)
Add-WindowsCapability -Online -Name OpenSSH.Client~~~~0.0.1.0

# Generate SSH key (if you don't have one)
ssh-keygen -t rsa -b 4096

# Your public key will be at: C:\Users\YourUsername\.ssh\id_rsa.pub
```

### Step 6: Deploy Infrastructure

```powershell
# Navigate to terraform
cd C:\path\to\aws-k8s-gitops-platform\terraform

# Copy and edit config
Copy-Item terraform.tfvars.example terraform.tfvars
notepad terraform.tfvars

# Update public_key_path to Windows path:
# public_key_path = "C:/Users/YourUsername/.ssh/id_rsa.pub"

# Deploy
terraform init
terraform apply
```

### Step 7: Run Ansible

```powershell
cd ..\ansible

# Run playbooks
ansible-playbook playbooks/site.yml
```

---

## Troubleshooting

### WSL2 Not Installing

```powershell
# Enable WSL feature
dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart

# Enable Virtual Machine Platform
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart

# Restart computer
# Download and install WSL2 kernel update from:
# https://aka.ms/wsl2kernel
```

### Ansible Connection Issues from Windows

Check your inventory file uses Windows-style paths:

```ini
# In ansible/inventory/hosts.ini
ansible_ssh_private_key_file=C:/path/to/key.pem
```

### Python SSL Certificate Errors

```powershell
pip install --upgrade certifi
```

### Terraform Command Not Found

```powershell
# Add Terraform to PATH
$env:Path += ";C:\terraform"

# Make it permanent (PowerShell as Admin)
[Environment]::SetEnvironmentVariable("Path", $env:Path + ";C:\terraform", "Machine")
```

---

## Recommended Workflow

**For Best Experience:**

1. **Use WSL2** for running Ansible (Linux compatibility)
2. **Use Windows** for:
   - Code editing (VS Code, Notepad++, etc.)
   - Git operations
   - Accessing Jenkins/Argo CD web UIs
3. **Access Windows files from WSL**: `/mnt/c/Users/YourUsername/...`
4. **Access WSL files from Windows**: `\\wsl$\Ubuntu\home\yourname\...`

---

## Quick Reference Commands

### WSL2 Commands

```bash
# Open WSL from Windows
wsl

# Exit WSL
exit

# Check WSL version
wsl -l -v

# Stop WSL
wsl --shutdown

# Update WSL
wsl --update
```

### File Path Conversions

```bash
# Windows path: C:\Users\John\project
# WSL path:     /mnt/c/Users/John/project

# WSL path:     /home/john/project
# Windows path: \\wsl$\Ubuntu\home\john\project
```

### SSH from Windows to Jenkins/K8s

```powershell
# SSH to Jenkins
ssh -i C:\path\to\key.pem ubuntu@<jenkins-ip>

# SSH to K8s master via ProxyJump
ssh -i C:\path\to\key.pem -J ubuntu@<jenkins-ip> ubuntu@<master-ip>
```

---

## Additional Resources

- **WSL2 Documentation**: https://docs.microsoft.com/en-us/windows/wsl/
- **Docker Desktop**: https://docs.docker.com/desktop/windows/
- **Ansible on Windows**: https://docs.ansible.com/ansible/latest/os_guide/windows_faq.html
- **Git for Windows**: https://gitforwindows.org/

---

## Summary

✅ **Best Option**: WSL2 + automated setup script  
✅ **Easiest Option**: Docker Desktop  
✅ **Native Option**: Python + pip (with some limitations)  

Choose the option that works best for your setup!
