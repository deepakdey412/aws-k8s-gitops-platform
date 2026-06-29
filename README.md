# aws-k8s-gitops-platform

A production-ready infrastructure-as-code project that provisions a complete GitOps platform on AWS using Terraform, Ansible, and Kubernetes. This platform includes a self-managed kubeadm Kubernetes cluster, Jenkins CI/CD, and Argo CD for continuous delivery.

---

## ⚠️ IMPORTANT COST WARNING

**This infrastructure is NOT eligible for AWS Free Tier and will incur charges immediately upon deployment.**

### Estimated Costs (ap-south-1 region):

- **NAT Gateway**: ~$0.045/hour (~$32.40/month) + data transfer costs
- **4x t3.micro EC2 instances**: ~$0.0104/hour each (~$30.00/month total)
- **Elastic IPs**: Free while attached; $0.005/hour if unattached
- **EBS volumes**: 4x 20GB gp2 volumes (~$3.20/month total)
- **Data transfer**: Variable based on usage

**Total estimated cost: ~$65-75 USD/month**

### 🛑 To avoid ongoing charges:

```bash
# Destroy all resources when done
cd terraform/
terraform destroy -auto-approve

# Or use the helper script
./scripts/destroy.sh
```

**Always verify resource deletion in the AWS Console after running destroy.**

---

## Architecture Overview

This project deploys a complete GitOps platform across AWS infrastructure:

- **Terraform** provisions VPC, subnets, NAT Gateway, security groups, and 4x EC2 instances
- **Ansible** configures all nodes, installs dependencies, and bootstraps the Kubernetes cluster
- **Kubernetes** (kubeadm) creates a 1-master, 2-worker cluster with Calico CNI
- **Jenkins** orchestrates the entire deployment pipeline
- **Argo CD** enables GitOps-based continuous delivery

### High-Level Architecture

```mermaid
graph TB
    subgraph AWS["AWS Cloud (ap-south-1)"]
        subgraph VPC["VPC 10.0.0.0/16"]
            subgraph PublicSubnet["Public Subnet 10.0.1.0/24"]
                IGW[Internet Gateway]
                NAT[NAT Gateway]
                Jenkins[EC2: jenkins-server<br/>t3.micro<br/>Public IP]
            end
            
            subgraph PrivateSubnet["Private Subnet 10.0.2.0/24"]
                subgraph K8S["Kubernetes Cluster (kubeadm)"]
                    Master[EC2: k8s-master<br/>t3.micro<br/>Control Plane]
                    Worker1[EC2: k8s-worker-1<br/>t3.micro<br/>Worker Node]
                    Worker2[EC2: k8s-worker-2<br/>t3.micro<br/>Worker Node]
                    
                    subgraph MasterPods["Master Node Pods"]
                        APIServer[kube-apiserver]
                        Scheduler[kube-scheduler]
                        Controller[kube-controller-manager]
                        ETCD[etcd]
                    end
                    
                    subgraph CNI["Calico CNI"]
                        CalicoNode[calico-node<br/>DaemonSet]
                        CalicoController[calico-kube-controllers]
                    end
                    
                    subgraph ArgoCD["Argo CD (argocd namespace)"]
                        ArgoServer[argocd-server<br/>NodePort 30443]
                        ArgoRepo[argocd-repo-server]
                        ArgoApp[argocd-application-controller]
                    end
                end
            end
        end
    end
    
    Internet[Internet] --> IGW
    IGW --> Jenkins
    Jenkins --> |SSH Bastion<br/>ProxyJump| Master
    Jenkins --> |SSH Bastion<br/>ProxyJump| Worker1
    Jenkins --> |SSH Bastion<br/>ProxyJump| Worker2
    Master --> NAT
    Worker1 --> NAT
    Worker2 --> NAT
    NAT --> IGW
    
    Master --> APIServer
    Worker1 --> APIServer
    Worker2 --> APIServer
    
    style AWS fill:#FF9900,stroke:#232F3E,stroke-width:2px,color:#fff
    style VPC fill:#7AA116,stroke:#4B6B1C,stroke-width:2px,color:#fff
    style PublicSubnet fill:#147EBA,stroke:#0E5A8A,stroke-width:2px,color:#fff
    style PrivateSubnet fill:#248814,stroke:#1A6B0F,stroke-width:2px,color:#fff
    style K8S fill:#326CE5,stroke:#1A4D99,stroke-width:2px,color:#fff
    style ArgoCD fill:#EF7B4D,stroke:#C85A35,stroke-width:2px,color:#fff
```

### Network Topology

```mermaid
graph TD
    Internet[Internet] --> IGW[Internet Gateway]
    
    subgraph VPC["VPC: 10.0.0.0/16"]
        IGW --> PublicRT[Public Route Table]
        
        subgraph PublicSubnet["Public Subnet: 10.0.1.0/24<br/>AZ: ap-south-1a"]
            PublicRT --> Jenkins[jenkins-server<br/>10.0.1.X<br/>Public IP: Y.Y.Y.Y]
            PublicRT --> NAT[NAT Gateway<br/>Elastic IP: Z.Z.Z.Z]
        end
        
        NAT --> PrivateRT[Private Route Table<br/>Default: 0.0.0.0/0 -> NAT]
        
        subgraph PrivateSubnet["Private Subnet: 10.0.2.0/24<br/>AZ: ap-south-1a"]
            PrivateRT --> Master[k8s-master<br/>10.0.2.X<br/>No Public IP]
            PrivateRT --> Worker1[k8s-worker-1<br/>10.0.2.Y<br/>No Public IP]
            PrivateRT --> Worker2[k8s-worker-2<br/>10.0.2.Z<br/>No Public IP]
        end
    end
    
    Jenkins -->|SSH Port 22<br/>ProxyJump| Master
    Jenkins -->|SSH Port 22<br/>ProxyJump| Worker1
    Jenkins -->|SSH Port 22<br/>ProxyJump| Worker2
    
    Master -->|Internet Access<br/>via NAT| NAT
    Worker1 -->|Internet Access<br/>via NAT| NAT
    Worker2 -->|Internet Access<br/>via NAT| NAT
    
    style Internet fill:#E8E8E8,stroke:#333,stroke-width:2px
    style VPC fill:#E1F5E1,stroke:#4CAF50,stroke-width:3px
    style PublicSubnet fill:#BBDEFB,stroke:#2196F3,stroke-width:2px
    style PrivateSubnet fill:#C8E6C9,stroke:#66BB6A,stroke-width:2px
    style Jenkins fill:#FF9800,stroke:#E65100,stroke-width:2px,color:#fff
    style Master fill:#3F51B5,stroke:#1A237E,stroke-width:2px,color:#fff
    style Worker1 fill:#3F51B5,stroke:#1A237E,stroke-width:2px,color:#fff
    style Worker2 fill:#3F51B5,stroke:#1A237E,stroke-width:2px,color:#fff
```

---

## Repository Structure

```
aws-k8s-gitops-platform/
├── README.md                          # This file
├── QUICKSTART.md                      # Fast-path deployment guide
├── .gitignore                         # Git ignore patterns
│
├── terraform/                         # Terraform infrastructure code
│   ├── providers.tf                   # AWS provider configuration
│   ├── versions.tf                    # Terraform version constraints
│   ├── variables.tf                   # Input variable definitions
│   ├── terraform.tfvars.example       # Example variable values (copy to terraform.tfvars)
│   ├── main.tf                        # Main resource definitions
│   ├── locals.tf                      # Local values and computed variables
│   ├── vpc.tf                         # VPC resource definitions
│   ├── network.tf                     # Subnets, route tables, IGW, NAT
│   ├── security-groups.tf             # Security group rules
│   ├── iam.tf                         # IAM roles and policies
│   ├── ec2.tf                         # EC2 instance definitions
│   ├── outputs.tf                     # Output values
│   └── templates/
│       └── inventory.tpl              # Ansible inventory template
│
├── ansible/                           # Ansible configuration management
│   ├── ansible.cfg                    # Ansible configuration
│   ├── requirements.yml               # Ansible Galaxy dependencies
│   ├── inventory/
│   │   ├── README.md                  # Inventory documentation
│   │   └── hosts.ini                  # Auto-generated by Terraform (gitignored)
│   ├── group_vars/                    # Group-level variables
│   │   ├── all.yml                    # Variables for all hosts
│   │   ├── jenkins.yml                # Jenkins-specific variables
│   │   ├── k8s_master.yml             # Master node variables
│   │   └── k8s_workers.yml            # Worker node variables
│   ├── host_vars/                     # Host-specific variables
│   │   ├── jenkins-server.yml
│   │   ├── k8s-master.yml
│   │   ├── k8s-worker-1.yml
│   │   └── k8s-worker-2.yml
│   ├── playbooks/                     # Ansible playbooks
│   │   ├── site.yml                   # Main orchestration playbook
│   │   ├── bootstrap.yml              # Common node setup
│   │   ├── jenkins.yml                # Jenkins installation
│   │   ├── kubernetes.yml             # Kubernetes package setup
│   │   ├── cluster.yml                # Cluster initialization
│   │   └── argocd.yml                 # Argo CD installation
│   └── roles/                         # Ansible roles
│       ├── common/                    # Base packages and system config
│       ├── docker/                    # Docker installation
│       ├── containerd/                # Containerd runtime
│       ├── kubernetes/                # kubeadm, kubelet, kubectl
│       ├── master/                    # Control plane initialization
│       ├── worker/                    # Worker node join
│       ├── jenkins/                   # Jenkins + tooling installation
│       └── argocd/                    # Argo CD deployment
│
├── jenkins/                           # Jenkins configuration
│   ├── Jenkinsfile                    # CI/CD pipeline definition
│   └── CREDENTIALS.md                 # Jenkins credentials setup guide
│
├── kubernetes/                        # Kubernetes manifests
│   ├── argocd/
│   │   ├── bootstrap.yaml             # Argo CD namespace and bootstrap resources
│   │   ├── application-manifest-example.yaml  # Example Application CRD
│   │   └── repository-config-example.yaml     # Example repository Secret
│   └── manifests/                     # Application manifests (your apps go here)
│
├── scripts/                           # Helper scripts
│   ├── verify-cluster.sh              # Cluster health verification
│   ├── destroy.sh                     # Safe infrastructure teardown
│   └── generate-inventory.sh          # Inventory verification
│
└── docs/                              # Documentation and assets
    └── screenshots/                   # Architecture diagrams and screenshots
        └── .gitkeep
```

---


## Prerequisites

Before deploying this platform, ensure you have the following installed and configured:

### Required Tools

1. **Terraform** >= 1.6.0
   - [Installation Guide](https://developer.hashicorp.com/terraform/downloads)
   - Verify: `terraform version`

2. **Ansible** >= 2.15
   - [Installation Guide](https://docs.ansible.com/ansible/latest/installation_guide/index.html)
   - Verify: `ansible --version`

3. **AWS CLI** >= 2.0
   - [Installation Guide](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
   - Verify: `aws --version`

4. **kubectl** >= 1.30
   - [Installation Guide](https://kubernetes.io/docs/tasks/tools/)
   - Verify: `kubectl version --client`

5. **SSH Client**
   - OpenSSH (pre-installed on macOS/Linux, available on Windows via Git Bash or WSL)

### AWS Account Setup

1. **AWS Account**: Active AWS account with programmatic access
2. **IAM Permissions**: Your IAM user/role must have the following permissions:
   - `ec2:*` (EC2 Full Access)
   - `vpc:*` (VPC Full Access)
   - `iam:CreateRole`, `iam:AttachRolePolicy`, `iam:PassRole` (IAM role management)
   - `elasticloadbalancing:*` (if adding load balancers)

3. **AWS CLI Configuration**:
   ```bash
   aws configure
   # AWS Access Key ID: YOUR_ACCESS_KEY
   # AWS Secret Access Key: YOUR_SECRET_KEY
   # Default region name: ap-south-1
   # Default output format: json
   ```

4. **Service Quotas** (verify in AWS Console):
   - VPCs: At least 1 available
   - Elastic IPs: At least 2 available
   - EC2 Instances (t3.micro): At least 4 available

### SSH Key Setup

You have two options:

**Option 1: Use an existing SSH key pair**
```bash
# Copy your public key path for terraform.tfvars
ls ~/.ssh/id_rsa.pub  # Or your key path
```

**Option 2: Let Terraform generate a new key pair** (recommended for testing)
- Leave `public_key_path = ""` in `terraform.tfvars`
- Terraform will auto-generate a key pair and store the private key in its output

---

## Deployment Instructions

### Step 1: Configure Terraform Variables

1. Copy the example variables file:
   ```bash
   cd terraform/
   cp terraform.tfvars.example terraform.tfvars
   ```

2. Edit `terraform.tfvars` with your values:
   ```hcl
   # terraform/terraform.tfvars
   
   project_name = "aws-k8s-gitops-platform"
   environment  = "dev"
   aws_region   = "ap-south-1"
   
   # Networking
   vpc_cidr              = "10.0.0.0/16"
   public_subnet_cidr    = "10.0.1.0/24"
   private_subnet_cidr   = "10.0.2.0/24"
   availability_zone     = "ap-south-1a"
   
   # Security (IMPORTANT: Restrict to your IP in production)
   allowed_ssh_cidr   = "0.0.0.0/0"  # ⚠️  Change to YOUR_IP/32
   allowed_http_cidr  = "0.0.0.0/0"  # ⚠️  Change to YOUR_IP/32
   allowed_https_cidr = "0.0.0.0/0"  # ⚠️  Change to YOUR_IP/32
   
   # SSH Key (choose one option)
   # Option 1: Use existing key
   public_key_path = "~/.ssh/id_rsa.pub"
   
   # Option 2: Let Terraform generate a key (leave empty)
   # public_key_path = ""
   
   # EC2 Configuration
   ami_id               = "ami-01a00762f46d584a1"  # Ubuntu 22.04 LTS (DO NOT CHANGE)
   instance_type_jenkins = "t3.micro"
   instance_type_master  = "t3.micro"
   instance_type_worker  = "t3.micro"
   root_volume_size     = 20
   ```

3. **Security Note**: For production, always restrict `allowed_*_cidr` variables to your specific IP address or CIDR range.

### Step 2: Provision Infrastructure with Terraform

```bash
cd terraform/

# Initialize Terraform (downloads providers)
terraform init

# Validate configuration
terraform validate

# Preview changes
terraform plan

# Apply infrastructure (creates all AWS resources)
terraform apply

# Review the plan output, then type 'yes' to confirm
```

**Expected output**:
- VPC, subnets, IGW, NAT Gateway created
- 4x EC2 instances launched (jenkins-server, k8s-master, k8s-worker-1, k8s-worker-2)
- Security groups configured
- Ansible inventory file generated at `ansible/inventory/hosts.ini`

**Important Terraform Outputs**:
```bash
terraform output

# Key outputs:
# - jenkins_public_ip: Access Jenkins UI here
# - k8s_master_private_ip: Master node IP (SSH via Jenkins bastion)
# - ssh_private_key_pem: Private key (if Terraform generated it)
```

If Terraform generated the SSH key, save it:
```bash
terraform output -raw ssh_private_key_pem > ../aws-k8s-gitops-platform-key.pem
chmod 600 ../aws-k8s-gitops-platform-key.pem
```

### Step 3: Verify Ansible Inventory

```bash
cd ../ansible/

# Verify the inventory file was generated
cat inventory/hosts.ini

# OR use the helper script
../scripts/generate-inventory.sh
```

The inventory should show:
- `jenkins-server` with a public IP
- `k8s-master`, `k8s-worker-1`, `k8s-worker-2` with private IPs
- ProxyJump configuration pointing to the Jenkins public IP

### Step 4: Run Ansible Playbooks

```bash
cd ansible/

# Run the main site playbook (deploys everything)
ansible-playbook playbooks/site.yml

# This will:
# 1. Bootstrap all nodes (common role)
# 2. Install Docker + Jenkins on jenkins-server
# 3. Install containerd + Kubernetes packages on k8s nodes
# 4. Initialize the control plane on k8s-master
# 5. Join workers to the cluster
# 6. Install Argo CD
```

**Expected Duration**: 15-25 minutes depending on network speed and AWS instance initialization time.

**Watch for**:
- SSH connectivity via ProxyJump (Jenkins as bastion)
- Kubeadm init output (shows join command)
- Calico CNI installation
- Worker nodes joining successfully
- Argo CD pod rollout

### Step 5: Verify Kubernetes Cluster

```bash
# Export kubeconfig (fetched by Ansible)
export KUBECONFIG=$(pwd)/../kubernetes/kubeconfig

# Check cluster nodes
kubectl get nodes -o wide

# Expected output: 1 master + 2 workers, all "Ready"

# Check all pods
kubectl get pods -A

# Verify Calico
kubectl get pods -n kube-system -l k8s-app=calico-node

# Verify Argo CD
kubectl get pods -n argocd

# OR use the verification script
../scripts/verify-cluster.sh
```

---

## Accessing Services

### Jenkins

1. **Access the Jenkins UI**:
   ```bash
   # Get the Jenkins public IP from Terraform output
   cd terraform/
   terraform output jenkins_public_ip
   
   # Open in browser
   http://<jenkins_public_ip>:8080
   ```

2. **Retrieve the initial admin password**:
   ```bash
   # Password is saved locally by Ansible
   cat /tmp/jenkins_initial_admin_password.txt
   
   # OR SSH to Jenkins server
   ssh -i /path/to/key.pem ubuntu@<jenkins_public_ip>
   sudo cat /var/lib/jenkins/secrets/initialAdminPassword
   ```

3. **Complete Jenkins setup**:
   - Install suggested plugins
   - Create an admin user
   - Configure Jenkins URL
   - Install additional plugins: **Pipeline**, **Git**, **AWS Credentials**, **SSH Agent**

4. **Add required credentials** (see `jenkins/CREDENTIALS.md`):
   - `aws-credentials`: AWS Access Key + Secret
   - `ssh-private-key`: SSH key for Ansible

5. **Create a pipeline job**:
   - New Item → Pipeline
   - Pipeline definition: Pipeline script from SCM
   - SCM: Git
   - Repository URL: Your Git repo URL
   - Script Path: `jenkins/Jenkinsfile`

### Argo CD

1. **Get the Argo CD admin password**:
   ```bash
   # Password is saved locally by Ansible
   cat /tmp/argocd_admin_password.txt
   
   # OR retrieve from Kubernetes secret
   export KUBECONFIG=kubernetes/kubeconfig
   kubectl get secret argocd-initial-admin-secret -n argocd \
     -o jsonpath='{.data.password}' | base64 -d && echo
   ```

2. **Access the Argo CD UI**:
   ```bash
   # Get the master node private IP
   cd terraform/
   terraform output k8s_master_private_ip
   
   # Set up SSH tunnel via Jenkins bastion
   ssh -i /path/to/key.pem -L 30443:<k8s_master_private_ip>:30443 \
     ubuntu@<jenkins_public_ip>
   
   # Open in browser
   https://localhost:30443
   
   # Login:
   # Username: admin
   # Password: (from step 1)
   ```

3. **Alternative: Access via kubectl port-forward**:
   ```bash
   export KUBECONFIG=kubernetes/kubeconfig
   kubectl port-forward svc/argocd-server -n argocd 8443:443
   
   # Open in browser
   https://localhost:8443
   ```

4. **Deploy your first application**:
   - See `kubernetes/argocd/application-manifest-example.yaml`
   - Edit the Git repository URL and path
   - Apply: `kubectl apply -f kubernetes/argocd/application-manifest-example.yaml`

---

## Workflow Diagrams

### Terraform Workflow

```mermaid
graph LR
    A[terraform init] --> B[terraform validate]
    B --> C[terraform plan]
    C --> D{Review Plan}
    D -->|Approve| E[terraform apply]
    D -->|Reject| F[Modify Config]
    F --> C
    E --> G[Infrastructure Created]
    G --> H[Inventory Generated]
    H --> I[Outputs Available]
```

### Ansible Workflow

```mermaid
graph TD
    A[ansible-playbook site.yml] --> B[bootstrap.yml]
    B --> C[Run common role on all hosts]
    C --> D[jenkins.yml]
    D --> E[Install Docker + Jenkins]
    E --> F[kubernetes.yml]
    F --> G[Install containerd + kubeadm]
    G --> H[cluster.yml]
    H --> I[kubeadm init on master]
    I --> J[Wait for control plane]
    J --> K[Install Calico CNI]
    K --> L[Generate join command]
    L --> M[kubeadm join on workers]
    M --> N[Fetch kubeconfig]
    N --> O[argocd.yml]
    O --> P[Install Argo CD]
    P --> Q[Patch service to NodePort]
    Q --> R[Retrieve admin password]
    R --> S[Deployment Complete]
```

### CI/CD Pipeline Flow

```mermaid
graph TD
    A[Developer Push] --> B[GitHub/GitLab]
    B --> C[Jenkins Webhook Trigger]
    C --> D[Checkout Code]
    D --> E[Terraform Init/Validate/Plan]
    E --> F[Terraform Apply]
    F --> G[Generate Ansible Inventory]
    G --> H[Run Ansible Playbooks]
    H --> I[Bootstrap Kubernetes Cluster]
    I --> J[Install Calico CNI]
    J --> K[Install Argo CD]
    K --> L[Health Checks]
    L --> M{All Checks Pass?}
    M -->|Yes| N[Deployment Success]
    M -->|No| O[Rollback/Alert]
    N --> P[Argo CD Syncs Apps]
    P --> Q[Applications Running]
```

### Kubernetes Architecture

```mermaid
graph TB
    subgraph ControlPlane["Control Plane (k8s-master)"]
        API[kube-apiserver<br/>:6443]
        ETCD[etcd<br/>:2379-2380]
        Scheduler[kube-scheduler]
        Controller[kube-controller-manager]
        CCM[cloud-controller-manager]
    end
    
    subgraph Worker1["Worker Node 1"]
        Kubelet1[kubelet]
        KubeProxy1[kube-proxy]
        Containerd1[containerd]
        Pods1[Application Pods]
    end
    
    subgraph Worker2["Worker Node 2"]
        Kubelet2[kubelet]
        KubeProxy2[kube-proxy]
        Containerd2[containerd]
        Pods2[Application Pods]
    end
    
    subgraph Networking["Calico CNI"]
        CalicoNode[calico-node<br/>DaemonSet]
        CalicoController[calico-kube-controllers]
        Felix[Felix<br/>BGP Agent]
    end
    
    subgraph GitOps["Argo CD"]
        ArgoServer[argocd-server]
        ArgoRepo[argocd-repo-server]
        ArgoApp[argocd-application-controller]
        Git[Git Repository]
    end
    
    API --> ETCD
    Scheduler --> API
    Controller --> API
    Kubelet1 --> API
    Kubelet2 --> API
    Kubelet1 --> Containerd1
    Kubelet2 --> Containerd2
    Containerd1 --> Pods1
    Containerd2 --> Pods2
    
    CalicoNode --> Kubelet1
    CalicoNode --> Kubelet2
    CalicoController --> API
    
    ArgoApp --> API
    ArgoRepo --> Git
    ArgoServer --> ArgoApp
```

### Argo CD Workflow

```mermaid
sequenceDiagram
    participant Dev as Developer
    participant Git as Git Repository
    participant Argo as Argo CD
    participant K8s as Kubernetes API
    participant Pods as Application Pods
    
    Dev->>Git: Push manifest changes
    Git->>Argo: Webhook notification (optional)
    Argo->>Git: Poll for changes (every 3min)
    Argo->>Argo: Detect drift from Git
    Argo->>K8s: Apply manifest changes
    K8s->>Pods: Create/Update/Delete pods
    Pods->>K8s: Report status
    K8s->>Argo: Sync status update
    Argo->>Argo: Mark sync complete
    Argo->>Dev: UI/CLI notification
```

### Jenkins Pipeline Stages

```mermaid
graph LR
    A[Checkout] --> B[Terraform Init]
    B --> C[Terraform Validate]
    C --> D[Terraform Plan]
    D --> E[Terraform Apply]
    E --> F[Generate Inventory]
    F --> G[Run Ansible]
    G --> H[Bootstrap Kubernetes]
    H --> I[Install Calico]
    I --> J[Verify Cluster]
    J --> K[Install Argo CD]
    K --> L[Health Check]
    L --> M[Success]
    
    style A fill:#90EE90
    style M fill:#90EE90
    style L fill:#FFD700
```

### Full Deployment Sequence

```mermaid
sequenceDiagram
    participant User
    participant Terraform
    participant AWS
    participant Ansible
    participant Jenkins
    participant Master as k8s-master
    participant Workers as k8s-workers
    participant ArgoCD as Argo CD
    
    User->>Terraform: terraform apply
    Terraform->>AWS: Provision VPC, Subnets, NAT
    Terraform->>AWS: Launch 4x EC2 instances
    AWS->>Terraform: Return IPs
    Terraform->>Terraform: Generate inventory
    Terraform->>User: Output IPs and key
    
    User->>Ansible: ansible-playbook site.yml
    Ansible->>Jenkins: Install Docker + Jenkins
    Ansible->>Master: Install containerd + kubeadm
    Ansible->>Workers: Install containerd + kubeadm
    Ansible->>Master: kubeadm init
    Master->>Master: Start control plane
    Master->>Master: Install Calico
    Master->>Ansible: Return join command
    Ansible->>Workers: kubeadm join
    Workers->>Master: Join cluster
    Master->>Ansible: Fetch kubeconfig
    Ansible->>Master: Install Argo CD
    Master->>Master: Deploy Argo CD pods
    Master->>Ansible: Return admin password
    Ansible->>User: Deployment complete
    
    User->>ArgoCD: Access UI
    ArgoCD->>User: Ready for GitOps
```

---

