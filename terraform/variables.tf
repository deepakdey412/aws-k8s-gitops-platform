# ==============================================================================
# variables.tf
# All input variables for the aws-k8s-gitops-platform Terraform project.
# Nothing is hardcoded in resource files; everything flows through here.
# ==============================================================================

# ------------------------------------------------------------------------------
# General Project Variables
# ------------------------------------------------------------------------------

variable "project_name" {
  description = "Name of the project, used as a prefix for resource naming and tagging."
  type        = string
  default     = "aws-k8s-gitops-platform"
}

variable "environment" {
  description = "Deployment environment name (e.g. dev, staging, prod)."
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS region in which all resources will be provisioned."
  type        = string
  default     = "ap-south-1"
}

# ------------------------------------------------------------------------------
# Networking Variables
# ------------------------------------------------------------------------------

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the public subnet (Jenkins server + NAT Gateway)."
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidr" {
  description = "CIDR block for the private subnet (Kubernetes master + workers)."
  type        = string
  default     = "10.0.2.0/24"
}

variable "availability_zone" {
  description = "Availability zone used for both the public and private subnets."
  type        = string
  default     = "ap-south-1a"
}

# ------------------------------------------------------------------------------
# Compute Variables
# ------------------------------------------------------------------------------

variable "ami_id" {
  description = "AMI ID to use for all EC2 instances. Must be Ubuntu Server 22.04 LTS in the target region."
  type        = string
  default     = "ami-01a00762f46d584a1"
}

variable "instance_type_jenkins" {
  description = "EC2 instance type for the Jenkins server."
  type        = string
  default     = "t3.micro"
}

variable "instance_type_master" {
  description = "EC2 instance type for the Kubernetes master node."
  type        = string
  default     = "t3.micro"
}

variable "instance_type_worker" {
  description = "EC2 instance type for the Kubernetes worker nodes."
  type        = string
  default     = "t3.micro"
}

variable "root_volume_size" {
  description = "Root EBS volume size (GiB) for all instances."
  type        = number
  default     = 20
}

# ------------------------------------------------------------------------------
# SSH / Key Pair Variables
# ------------------------------------------------------------------------------

variable "key_name" {
  description = "Name of the AWS EC2 Key Pair to create and attach to instances."
  type        = string
  default     = "aws-k8s-gitops-platform-key"
}

variable "public_key_path" {
  description = "Local filesystem path to an existing SSH public key to import into AWS. If empty, Terraform will generate a new key pair using the tls provider."
  type        = string
  default     = ""
}

# ------------------------------------------------------------------------------
# Security Variables
# ------------------------------------------------------------------------------

variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to SSH into the Jenkins server (restrict this to your IP in production, e.g. 1.2.3.4/32)."
  type        = string
  default     = "0.0.0.0/0"
}

variable "allowed_http_cidr" {
  description = "CIDR block allowed to access the Jenkins web UI on port 8080."
  type        = string
  default     = "0.0.0.0/0"
}

variable "allowed_https_cidr" {
  description = "CIDR block allowed to access HTTPS (443) on the Jenkins server."
  type        = string
  default     = "0.0.0.0/0"
}

# ------------------------------------------------------------------------------
# Kubernetes Networking Variables
# ------------------------------------------------------------------------------

variable "pod_network_cidr" {
  description = "CIDR block used by the Calico pod network (passed to kubeadm init)."
  type        = string
  default     = "192.168.0.0/16"
}

# ------------------------------------------------------------------------------
# Naming Variables for Instances
# ------------------------------------------------------------------------------

variable "jenkins_name" {
  description = "Name tag for the Jenkins server EC2 instance."
  type        = string
  default     = "jenkins-server"
}

variable "k8s_master_name" {
  description = "Name tag for the Kubernetes master EC2 instance."
  type        = string
  default     = "k8s-master"
}

variable "k8s_worker1_name" {
  description = "Name tag for the first Kubernetes worker EC2 instance."
  type        = string
  default     = "k8s-worker-1"
}

variable "k8s_worker2_name" {
  description = "Name tag for the second Kubernetes worker EC2 instance."
  type        = string
  default     = "k8s-worker-2"
}
