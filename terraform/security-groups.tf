# ==============================================================================
# security-groups.tf
# Three security groups: Jenkins, Kubernetes master, Kubernetes workers.
# Security-group references are used instead of broad CIDR rules wherever
# the traffic originates from a known group (e.g. SSH from Jenkins SG,
# pod networking between master/worker SGs).
# ==============================================================================

# ------------------------------------------------------------------------------
# Jenkins Security Group
# ------------------------------------------------------------------------------

resource "aws_security_group" "jenkins" {
  name        = "${local.name_prefix}-jenkins-sg"
  description = "Security group for the Jenkins server (public subnet)."
  vpc_id      = aws_vpc.main.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-jenkins-sg"
  })
}

resource "aws_security_group_rule" "jenkins_ssh_in" {
  type              = "ingress"
  security_group_id = aws_security_group.jenkins.id
  from_port         = 22
  to_port           = 22
  protocol          = "tcp"
  cidr_blocks       = [var.allowed_ssh_cidr]
  description       = "SSH access to Jenkins server"
}

resource "aws_security_group_rule" "jenkins_http_in" {
  type              = "ingress"
  security_group_id = aws_security_group.jenkins.id
  from_port         = 8080
  to_port           = 8080
  protocol          = "tcp"
  cidr_blocks       = [var.allowed_http_cidr]
  description       = "Jenkins web UI"
}

resource "aws_security_group_rule" "jenkins_https_in" {
  type              = "ingress"
  security_group_id = aws_security_group.jenkins.id
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  cidr_blocks       = [var.allowed_https_cidr]
  description       = "HTTPS access to Jenkins server"
}

resource "aws_security_group_rule" "jenkins_egress_all" {
  type              = "egress"
  security_group_id = aws_security_group.jenkins.id
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Allow all outbound traffic"
}

# ------------------------------------------------------------------------------
# Kubernetes Master Security Group
# ------------------------------------------------------------------------------

resource "aws_security_group" "master" {
  name        = "${local.name_prefix}-k8s-master-sg"
  description = "Security group for the Kubernetes control-plane node."
  vpc_id      = aws_vpc.main.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-k8s-master-sg"
  })
}

# SSH only from the Jenkins security group (Jenkins acts as the Ansible
# control node / bastion via ProxyJump).
resource "aws_security_group_rule" "master_ssh_from_jenkins" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.jenkins.id
  from_port                = 22
  to_port                  = 22
  protocol                 = "tcp"
  description              = "SSH from Jenkins server only"
}

# Kubernetes API server
resource "aws_security_group_rule" "master_api_from_jenkins" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.jenkins.id
  from_port                = 6443
  to_port                  = 6443
  protocol                 = "tcp"
  description              = "Kubernetes API server access from Jenkins (kubectl)"
}

resource "aws_security_group_rule" "master_api_self" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.master.id
  from_port                = 6443
  to_port                  = 6443
  protocol                 = "tcp"
  description              = "Kubernetes API server (self / control-plane internal)"
}

resource "aws_security_group_rule" "master_api_from_worker" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.worker.id
  from_port                = 6443
  to_port                  = 6443
  protocol                 = "tcp"
  description              = "Kubernetes API server access from worker nodes"
}

# etcd
resource "aws_security_group_rule" "master_etcd_self" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.master.id
  from_port                = 2379
  to_port                  = 2380
  protocol                 = "tcp"
  description              = "etcd server client API"
}

# kubelet API
resource "aws_security_group_rule" "master_kubelet_self" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.master.id
  from_port                = 10250
  to_port                  = 10250
  protocol                 = "tcp"
  description              = "Kubelet API (self)"
}

resource "aws_security_group_rule" "master_kubelet_from_worker" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.worker.id
  from_port                = 10250
  to_port                  = 10250
  protocol                 = "tcp"
  description              = "Kubelet API from worker nodes"
}

# kube-scheduler
resource "aws_security_group_rule" "master_scheduler_self" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.master.id
  from_port                = 10259
  to_port                  = 10259
  protocol                 = "tcp"
  description              = "kube-scheduler"
}

# kube-controller-manager
resource "aws_security_group_rule" "master_controller_manager_self" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.master.id
  from_port                = 10257
  to_port                  = 10257
  protocol                 = "tcp"
  description              = "kube-controller-manager"
}

# Pod networking (Calico/BGP + VXLAN) between master and worker nodes
resource "aws_security_group_rule" "master_pod_network_from_worker" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.worker.id
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  description              = "Pod network traffic from worker nodes (Calico)"
}

resource "aws_security_group_rule" "master_pod_network_self" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.master.id
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  description              = "Pod network traffic (self)"
}

resource "aws_security_group_rule" "master_nodeport_from_jenkins" {
  type                     = "ingress"
  security_group_id        = aws_security_group.master.id
  source_security_group_id = aws_security_group.jenkins.id
  from_port                = 30000
  to_port                  = 32767
  protocol                 = "tcp"
  description              = "NodePort services from Jenkins"
}

# Allow public access to ArgoCD NodePorts
resource "aws_security_group_rule" "master_nodeport_argocd_http_public" {
  type              = "ingress"
  security_group_id = aws_security_group.master.id
  from_port         = 30443
  to_port           = 30443
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Public access to ArgoCD UI HTTP"
}

resource "aws_security_group_rule" "master_nodeport_argocd_https_public" {
  type              = "ingress"
  security_group_id = aws_security_group.master.id
  from_port         = 30080
  to_port           = 30080
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Public access to ArgoCD UI HTTPS"
}

# Allow public access to specific NodePort for Java Calculator App
resource "aws_security_group_rule" "master_nodeport_app_public" {
  type              = "ingress"
  security_group_id = aws_security_group.master.id
  from_port         = 30081
  to_port           = 30081
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Public access to Java Calculator App NodePort"
}

resource "aws_security_group_rule" "master_egress_all" {
  type              = "egress"
  security_group_id = aws_security_group.master.id
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Allow all outbound traffic"
}

# ------------------------------------------------------------------------------
# Kubernetes Worker Security Group
# ------------------------------------------------------------------------------

resource "aws_security_group" "worker" {
  name        = "${local.name_prefix}-k8s-worker-sg"
  description = "Security group for the Kubernetes worker nodes."
  vpc_id      = aws_vpc.main.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-k8s-worker-sg"
  })
}

resource "aws_security_group_rule" "worker_ssh_from_jenkins" {
  type                     = "ingress"
  security_group_id        = aws_security_group.worker.id
  source_security_group_id = aws_security_group.jenkins.id
  from_port                = 22
  to_port                  = 22
  protocol                 = "tcp"
  description              = "SSH from Jenkins server only"
}

resource "aws_security_group_rule" "worker_kubelet_self" {
  type                     = "ingress"
  security_group_id        = aws_security_group.worker.id
  source_security_group_id = aws_security_group.worker.id
  from_port                = 10250
  to_port                  = 10250
  protocol                 = "tcp"
  description              = "Kubelet API (self)"
}

resource "aws_security_group_rule" "worker_kubelet_from_master" {
  type                     = "ingress"
  security_group_id        = aws_security_group.worker.id
  source_security_group_id = aws_security_group.master.id
  from_port                = 10250
  to_port                  = 10250
  protocol                 = "tcp"
  description              = "Kubelet API from master node"
}

# NodePort service range
resource "aws_security_group_rule" "worker_nodeport_from_jenkins" {
  type                     = "ingress"
  security_group_id        = aws_security_group.worker.id
  source_security_group_id = aws_security_group.jenkins.id
  from_port                = 30000
  to_port                  = 32767
  protocol                 = "tcp"
  description              = "NodePort service range reachable from Jenkins (Argo CD UI etc.)"
}

# Allow public access to ArgoCD NodePorts
resource "aws_security_group_rule" "worker_nodeport_argocd_http_public" {
  type              = "ingress"
  security_group_id = aws_security_group.worker.id
  from_port         = 30443
  to_port           = 30443
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Public access to ArgoCD UI HTTP"
}

resource "aws_security_group_rule" "worker_nodeport_argocd_https_public" {
  type              = "ingress"
  security_group_id = aws_security_group.worker.id
  from_port         = 30080
  to_port           = 30080
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Public access to ArgoCD UI HTTPS"
}

# Allow public access to specific NodePort for Java Calculator App
resource "aws_security_group_rule" "worker_nodeport_app_public" {
  type              = "ingress"
  security_group_id = aws_security_group.worker.id
  from_port         = 30081
  to_port           = 30081
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Public access to Java Calculator App NodePort"
}

resource "aws_security_group_rule" "worker_nodeport_self" {
  type                     = "ingress"
  security_group_id        = aws_security_group.worker.id
  source_security_group_id = aws_security_group.worker.id
  from_port                = 30000
  to_port                  = 32767
  protocol                 = "tcp"
  description              = "NodePort service range (self)"
}

resource "aws_security_group_rule" "worker_nodeport_from_master" {
  type                     = "ingress"
  security_group_id        = aws_security_group.worker.id
  source_security_group_id = aws_security_group.master.id
  from_port                = 30000
  to_port                  = 32767
  protocol                 = "tcp"
  description              = "NodePort service range from master"
}

# Pod networking (Calico/BGP + VXLAN) between worker nodes and master
resource "aws_security_group_rule" "worker_pod_network_from_master" {
  type                     = "ingress"
  security_group_id        = aws_security_group.worker.id
  source_security_group_id = aws_security_group.master.id
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  description              = "Pod network traffic from master node (Calico)"
}

resource "aws_security_group_rule" "worker_pod_network_self" {
  type                     = "ingress"
  security_group_id        = aws_security_group.worker.id
  source_security_group_id = aws_security_group.worker.id
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  description              = "Pod network traffic between worker nodes (Calico)"
}

resource "aws_security_group_rule" "worker_egress_all" {
  type              = "egress"
  security_group_id = aws_security_group.worker.id
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  description       = "Allow all outbound traffic"
}
