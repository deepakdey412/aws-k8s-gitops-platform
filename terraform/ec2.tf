# ==============================================================================
# ec2.tf
# SSH key pair (variable-driven: generate or import) and the 4 EC2 instances.
# ==============================================================================

# ------------------------------------------------------------------------------
# SSH Key Pair - Using Existing AWS Key Pair
# References an already existing key pair in AWS instead of creating/importing
# ------------------------------------------------------------------------------

data "aws_key_pair" "existing" {
  key_name = var.key_name
}

# ------------------------------------------------------------------------------
# EC2-1: Jenkins Server (Public Subnet, public IP enabled)
# ------------------------------------------------------------------------------

resource "aws_instance" "jenkins" {
  ami                         = var.ami_id
  instance_type               = var.instance_type_jenkins
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.jenkins.id]
  key_name                    = data.aws_key_pair.existing.key_name
  iam_instance_profile        = aws_iam_instance_profile.ec2_profile.name
  associate_public_ip_address = true

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type            = "gp3"
    delete_on_termination  = true
    encrypted               = true
  }

  tags = merge(local.common_tags, {
    Name = var.jenkins_name
    Role = "jenkins"
  })
}

# ------------------------------------------------------------------------------
# EC2-2: Kubernetes Master (Private Subnet, no public IP)
# ------------------------------------------------------------------------------

resource "aws_instance" "k8s_master" {
  ami                         = var.ami_id
  instance_type               = var.instance_type_master
  subnet_id                   = aws_subnet.private.id
  vpc_security_group_ids      = [aws_security_group.master.id]
  key_name                    = data.aws_key_pair.existing.key_name
  iam_instance_profile        = aws_iam_instance_profile.ec2_profile.name
  associate_public_ip_address = false

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type            = "gp3"
    delete_on_termination  = true
    encrypted               = true
  }

  tags = merge(local.common_tags, {
    Name = var.k8s_master_name
    Role = "k8s-master"
  })
}

# ------------------------------------------------------------------------------
# EC2-3: Kubernetes Worker 1 (Private Subnet, no public IP)
# ------------------------------------------------------------------------------

resource "aws_instance" "k8s_worker_1" {
  ami                         = var.ami_id
  instance_type               = var.instance_type_worker
  subnet_id                   = aws_subnet.private.id
  vpc_security_group_ids      = [aws_security_group.worker.id]
  key_name                    = data.aws_key_pair.existing.key_name
  iam_instance_profile        = aws_iam_instance_profile.ec2_profile.name
  associate_public_ip_address = false

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type            = "gp3"
    delete_on_termination  = true
    encrypted               = true
  }

  tags = merge(local.common_tags, {
    Name = var.k8s_worker1_name
    Role = "k8s-worker"
  })
}

# ------------------------------------------------------------------------------
# EC2-4: Kubernetes Worker 2 (Private Subnet, no public IP)
# ------------------------------------------------------------------------------

resource "aws_instance" "k8s_worker_2" {
  ami                         = var.ami_id
  instance_type               = var.instance_type_worker
  subnet_id                   = aws_subnet.private.id
  vpc_security_group_ids      = [aws_security_group.worker.id]
  key_name                    = data.aws_key_pair.existing.key_name
  iam_instance_profile        = aws_iam_instance_profile.ec2_profile.name
  associate_public_ip_address = false

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type            = "gp3"
    delete_on_termination  = true
    encrypted               = true
  }

  tags = merge(local.common_tags, {
    Name = var.k8s_worker2_name
    Role = "k8s-worker"
  })
}
