#!/bin/bash
# Helper script to run Ansible from WSL with correct paths

cd /mnt/c/Users/LENOVO/OneDrive/Desktop/DevOps-projects/Inomplete-projects/aws-k8s-gitops-platform/ansible

echo "================================="
echo "Running Ansible playbook..."
echo "================================="

ansible-playbook playbooks/site.yml

echo ""
echo "================================="
echo "Deployment complete!"
echo "================================="
