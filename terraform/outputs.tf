# ==============================================================================
# outputs.tf
# Exposes IPs, SSH commands, and generates ansible/inventory/hosts.ini
# directly from live Terraform state so Ansible always has fresh targets.
# ==============================================================================

output "jenkins_public_ip" {
  description = "Public IP address of the Jenkins server."
  value       = aws_instance.jenkins.public_ip
}

output "jenkins_private_ip" {
  description = "Private IP address of the Jenkins server."
  value       = aws_instance.jenkins.private_ip
}

output "k8s_master_private_ip" {
  description = "Private IP address of the Kubernetes master node."
  value       = aws_instance.k8s_master.private_ip
}

output "k8s_worker_1_private_ip" {
  description = "Private IP address of Kubernetes worker 1."
  value       = aws_instance.k8s_worker_1.private_ip
}

output "k8s_worker_2_private_ip" {
  description = "Private IP address of Kubernetes worker 2."
  value       = aws_instance.k8s_worker_2.private_ip
}

output "ssh_key_path" {
  description = "Local path to the private key used to SSH into all instances."
  value       = "Using existing AWS key pair '${var.key_name}'. Locate your matching private key file locally (e.g., ${var.key_name}.pem)"
}

output "ssh_command_jenkins" {
  description = "SSH command to connect to the Jenkins server directly."
  value       = "ssh -i /path/to/${var.key_name}.pem ubuntu@${aws_instance.jenkins.public_ip}"
}

output "ssh_command_k8s_master" {
  description = "SSH command to connect to the Kubernetes master via ProxyJump through Jenkins (private subnet, no direct public IP)."
  value       = "ssh -i /path/to/${var.key_name}.pem -o ProxyJump=ubuntu@${aws_instance.jenkins.public_ip} ubuntu@${aws_instance.k8s_master.private_ip}"
}

output "ssh_command_k8s_worker_1" {
  description = "SSH command to connect to worker 1 via ProxyJump through Jenkins."
  value       = "ssh -i /path/to/${var.key_name}.pem -o ProxyJump=ubuntu@${aws_instance.jenkins.public_ip} ubuntu@${aws_instance.k8s_worker_1.private_ip}"
}

output "ssh_command_k8s_worker_2" {
  description = "SSH command to connect to worker 2 via ProxyJump through Jenkins."
  value       = "ssh -i /path/to/${var.key_name}.pem -o ProxyJump=ubuntu@${aws_instance.jenkins.public_ip} ubuntu@${aws_instance.k8s_worker_2.private_ip}"
}

output "ssh_private_key_pem" {
  description = "Using existing AWS key pair - private key file should be in your local system"
  value       = "Using existing key pair '${var.key_name}' from AWS. Private key not managed by Terraform."
  sensitive   = true
}

# ------------------------------------------------------------------------------
# Generates ansible/inventory/hosts.ini automatically on every apply.
# Jenkins acts as the SSH bastion/ProxyJump host since master/workers sit
# in the private subnet with no public IPs.
# ------------------------------------------------------------------------------

resource "local_file" "ansible_inventory" {
  filename = "${path.module}/../ansible/inventory/hosts.ini"

  content = templatefile("${path.module}/templates/inventory.tpl", {
    jenkins_name           = var.jenkins_name
    jenkins_public_ip      = aws_instance.jenkins.public_ip
    k8s_master_name        = var.k8s_master_name
    k8s_master_private_ip  = aws_instance.k8s_master.private_ip
    k8s_worker1_name       = var.k8s_worker1_name
    k8s_worker1_private_ip = aws_instance.k8s_worker_1.private_ip
    k8s_worker2_name       = var.k8s_worker2_name
    k8s_worker2_private_ip = aws_instance.k8s_worker_2.private_ip
    ssh_key_path           = "${var.key_name}.pem"
  })
}
