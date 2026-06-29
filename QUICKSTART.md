# Quick Start Guide

## Overview

This repository provisions the **infrastructure layer only**:
- ✅ AWS VPC, subnets, NAT Gateway, security groups
- ✅ 4x EC2 instances (1 Jenkins server + 3 Kubernetes nodes)
- ✅ Self-managed Kubernetes cluster (kubeadm, 1 master + 2 workers)
- ✅ Calico CNI for pod networking
- ✅ Argo CD for GitOps-based continuous delivery

**Jenkins is deployed but NOT configured.** You'll manually configure Jenkins after infrastructure is ready.

---

## Complete Workflow

```
┌─────────────────────────────────────────────────────────────────┐
│ THIS REPO (Infrastructure)                                      │
│ 1. GitHub Actions → Terraform → Provision AWS resources        │
│ 2. Ansible → Configure all nodes + K8s cluster + Argo CD       │
│ 3. Result: Jenkins server + K8s cluster ready                  │
└─────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────┐
│ MANUAL STEP                                                     │
│ 1. SSH to Jenkins server                                       │
│ 2. Access Jenkins UI (http://jenkins-ip:8080)                  │
│ 3. Configure Jenkins pipeline pointing to your app repo        │
└─────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────┐
│ SEPARATE APP REPO (Application CI/CD)                          │
│ 1. Contains: Jenkinsfile + Dockerfile + K8s manifests          │
│ 2. Jenkins triggers on push                                    │
│ 3. Jenkins builds Docker image → Pushes to Docker Hub          │
│ 4. Jenkins updates K8s manifest with new image tag             │
│ 5. Pushes updated manifest to Git repo                         │
└─────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────┐
│ ARGO CD (GitOps)                                                │
│ 1. Argo CD detects manifest change in Git                      │
│ 2. Syncs new manifest to K8s cluster                           │
│ 3. Deploys application pods on worker nodes                    │
│ 4. Application running! ✓                                      │
└─────────────────────────────────────────────────────────────────┘
```

---

## Step 1: Deploy Infrastructure (5 minutes)

### Prerequisites
- AWS account with credentials configured
- GitHub repository secrets configured:
  - `AWS_ACCESS_KEY_ID`
  - `AWS_SECRET_ACCESS_KEY`

### Deploy via GitHub Actions

1. **Fork/clone this repository**
2. **Add GitHub Secrets**:
   - Go to: Settings → Secrets and variables → Actions → New repository secret
   - Add `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`

3. **Trigger deployment**:
   - Go to: Actions → Deploy Infrastructure → Run workflow
   - Select: `apply` + ☑️ Auto-approve
   - Click: Run workflow

4. **Wait 15-20 minutes** for:
   - Terraform to provision AWS resources
   - Ansible to configure all nodes
   - Kubernetes cluster initialization
   - Argo CD installation

5. **Check the Actions logs** for:
   - Jenkins public IP
   - Kubeconfig (download from artifacts)
   - Deployment status

---

## Step 2: Access Jenkins (Manual)

### Get Jenkins IP

```bash
# From GitHub Actions output (check the summary)
# OR use AWS Console to find jenkins-server public IP
# OR if you have Terraform locally:
cd terraform/
terraform output jenkins_public_ip
```

### Access Jenkins UI

```bash
# Open in browser
http://<JENKINS_PUBLIC_IP>:8080
```

### Get Initial Admin Password

**Option 1: SSH to Jenkins server**
```bash
# Download ssh-key.pem from GitHub Actions artifacts
chmod 600 ssh-key.pem
ssh -i ssh-key.pem ubuntu@<JENKINS_PUBLIC_IP>

# Retrieve password
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
```

**Option 2: From Ansible output**
```bash
# Check GitHub Actions logs → ansible job → output
# Password is saved in /tmp/jenkins_initial_admin_password.txt on the runner
```

### Setup Jenkins

1. Paste the initial admin password
2. Install suggested plugins
3. Create first admin user
4. Configure Jenkins URL: `http://<JENKINS_PUBLIC_IP>:8080`
5. Start using Jenkins

### Install Required Jenkins Plugins

**Manage Jenkins → Plugins → Available plugins:**
- Docker Pipeline
- Kubernetes CLI
- Git
- GitHub Integration
- Pipeline
- Credentials Binding

---

## Step 3: Configure Jenkins Pipeline (Manual)

### Add Credentials in Jenkins

**Manage Jenkins → Credentials → System → Global credentials**

1. **Docker Hub Credentials**:
   - Kind: Username with password
   - ID: `dockerhub-credentials`
   - Username: Your Docker Hub username
   - Password: Your Docker Hub token

2. **Kubernetes Config** (optional, if Jenkins pushes manifests):
   - Kind: Secret file
   - ID: `kubeconfig`
   - File: Upload `kubeconfig` from GitHub Actions artifacts

3. **Git Credentials** (if private repo):
   - Kind: Username with password OR SSH key
   - ID: `github-credentials`

### Create Pipeline Job

1. **New Item** → Enter name → **Pipeline** → OK
2. **Pipeline section**:
   - Definition: Pipeline script from SCM
   - SCM: Git
   - Repository URL: `https://github.com/YOUR_ORG/YOUR_APP_REPO.git`
   - Credentials: Select if private repo
   - Branch: `*/main`
   - Script Path: `Jenkinsfile`
3. **Save**

---

## Step 4: Verify Cluster is Ready

### Download Kubeconfig

```bash
# From GitHub Actions → verify job → Artifacts → kubeconfig
# OR if you ran Ansible manually:
export KUBECONFIG=kubernetes/kubeconfig

kubectl get nodes
# Expected: 3 nodes (1 master + 2 workers), all Ready

kubectl get pods -A
# Expected: All pods Running/Completed

kubectl get pods -n argocd
# Expected: All Argo CD pods Running
```

### Access Argo CD

**Get admin password:**
```bash
kubectl get secret argocd-initial-admin-secret -n argocd \
  -o jsonpath='{.data.password}' | base64 -d && echo
```

**Access UI via SSH tunnel:**
```bash
# Get K8s master private IP from GitHub Actions output
ssh -i ssh-key.pem -L 30443:<K8S_MASTER_PRIVATE_IP>:30443 ubuntu@<JENKINS_PUBLIC_IP>

# Open browser
https://localhost:30443

# Login:
# Username: admin
# Password: (from above command)
```

---

## Step 5: Prepare Your Application Repository

### Required Structure

```
your-app-repo/
├── Jenkinsfile                    # CI/CD pipeline
├── Dockerfile                     # Application container
├── src/                           # Application source code
│   └── app.py / index.js / etc
└── k8s-manifests/                 # Kubernetes manifests
    ├── deployment.yaml
    ├── service.yaml
    └── ingress.yaml (optional)
```

### Example Jenkinsfile

```groovy
pipeline {
    agent any
    
    environment {
        DOCKER_IMAGE = "yourdockerhub/app-name"
        IMAGE_TAG = "${BUILD_NUMBER}"
    }
    
    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }
        
        stage('Build Docker Image') {
            steps {
                sh "docker build -t ${DOCKER_IMAGE}:${IMAGE_TAG} ."
                sh "docker tag ${DOCKER_IMAGE}:${IMAGE_TAG} ${DOCKER_IMAGE}:latest"
            }
        }
        
        stage('Push to Docker Hub') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-credentials',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS'
                )]) {
                    sh "echo $DOCKER_PASS | docker login -u $DOCKER_USER --password-stdin"
                    sh "docker push ${DOCKER_IMAGE}:${IMAGE_TAG}"
                    sh "docker push ${DOCKER_IMAGE}:latest"
                }
            }
        }
        
        stage('Update Kubernetes Manifest') {
            steps {
                sh """
                    sed -i 's|image: ${DOCKER_IMAGE}:.*|image: ${DOCKER_IMAGE}:${IMAGE_TAG}|g' k8s-manifests/deployment.yaml
                    git config user.email "jenkins@example.com"
                    git config user.name "Jenkins"
                    git add k8s-manifests/deployment.yaml
                    git commit -m "Update image to ${IMAGE_TAG}" || true
                    git push origin main
                """
            }
        }
    }
}
```

### Example Deployment Manifest

```yaml
# k8s-manifests/deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
  namespace: default
spec:
  replicas: 2
  selector:
    matchLabels:
      app: my-app
  template:
    metadata:
      labels:
        app: my-app
    spec:
      containers:
      - name: my-app
        image: yourdockerhub/app-name:latest  # Jenkins updates this
        ports:
        - containerPort: 8080
---
apiVersion: v1
kind: Service
metadata:
  name: my-app-service
  namespace: default
spec:
  selector:
    app: my-app
  ports:
  - port: 80
    targetPort: 8080
  type: NodePort
```

---

## Step 6: Configure Argo CD Application

### Create Argo CD Application

1. **Via UI**:
   - Login to Argo CD (https://localhost:30443)
   - Click **+ NEW APP**
   - Fill in:
     - Application Name: `my-app`
     - Project: `default`
     - Sync Policy: `Automatic`
     - Repository URL: `https://github.com/YOUR_ORG/YOUR_APP_REPO.git`
     - Path: `k8s-manifests`
     - Cluster: `https://kubernetes.default.svc`
     - Namespace: `default`
   - Click **CREATE**

2. **Via kubectl** (use the example in `kubernetes/argocd/application-manifest-example.yaml`):
   ```bash
   kubectl apply -f kubernetes/argocd/application-manifest-example.yaml
   ```

---

## Step 7: Test the Complete Flow

### Trigger the Pipeline

1. Push code to your application repository
2. Jenkins detects the push (configure webhook or poll SCM)
3. Jenkins runs the pipeline:
   - ✓ Builds Docker image
   - ✓ Pushes to Docker Hub
   - ✓ Updates manifest with new image tag
   - ✓ Commits and pushes manifest change
4. Argo CD detects the manifest change
5. Argo CD syncs the new image to Kubernetes
6. Pods are updated with the new image
7. Application is running! ✓

### Verify Deployment

```bash
export KUBECONFIG=kubernetes/kubeconfig

# Check Argo CD application status
kubectl get applications -n argocd

# Check your application pods
kubectl get pods -n default

# Check service
kubectl get svc -n default

# Test application (if NodePort service)
curl http://<K8S_WORKER_IP>:<NODEPORT>
```

---

## Troubleshooting

### Infrastructure deployment failed
```bash
# Check GitHub Actions logs
# Common issues:
# - AWS credentials incorrect
# - Service quota exceeded
# - Region/AZ unavailable
```

### Ansible configuration failed
```bash
# SSH connectivity issues
# - Wait 2-3 minutes after terraform apply for instances to initialize
# - Check security groups allow SSH (port 22)
# - Verify SSH key is correct
```

### Jenkins not accessible
```bash
# Check Jenkins service
ssh -i ssh-key.pem ubuntu@<JENKINS_PUBLIC_IP>
sudo systemctl status jenkins

# Check port 8080 is open
sudo netstat -tlnp | grep 8080
```

### Kubernetes nodes not Ready
```bash
export KUBECONFIG=kubernetes/kubeconfig
kubectl get nodes
kubectl describe node <node-name>

# Common issues:
# - Calico not fully deployed
# - Network plugin issues
# - Insufficient resources
```

### Argo CD not syncing
```bash
# Check application status
kubectl get application my-app -n argocd -o yaml

# Check Argo CD logs
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-application-controller

# Force sync
kubectl patch application my-app -n argocd \
  --type merge -p '{"operation":{"initiatedBy":{"username":"admin"},"sync":{"revision":"HEAD"}}}'
```

---

## Cost Reminder

**💰 This infrastructure costs ~$65-75/month**

### Destroy Everything When Done

**Option 1: GitHub Actions**
```bash
# Go to: Actions → Deploy Infrastructure → Run workflow
# Select: destroy + ☑️ Auto-approve
```

**Option 2: Local Terraform**
```bash
cd terraform/
terraform destroy -auto-approve

# OR use helper script
../scripts/destroy.sh
```

**Always verify in AWS Console that all resources are deleted!**

---

## Summary

✅ **This repo**: Infrastructure provisioning (GitHub Actions + Terraform + Ansible)  
✅ **Manual step**: Configure Jenkins pipeline pointing to app repo  
✅ **App repo**: Contains Jenkinsfile + Dockerfile + manifests  
✅ **Jenkins**: Builds image → Pushes to Docker Hub → Updates manifest  
✅ **Argo CD**: Detects manifest change → Deploys to Kubernetes  
✅ **Result**: GitOps-powered CI/CD pipeline! 🚀

---

## Next Steps

1. ✅ Deploy this infrastructure repo via GitHub Actions
2. ✅ Access Jenkins and complete initial setup
3. ✅ Configure Jenkins credentials (Docker Hub, Git)
4. ✅ Create Jenkins pipeline job pointing to your app repo
5. ✅ Configure Argo CD application pointing to your app repo manifests
6. ✅ Push code to trigger the full CI/CD flow
7. ✅ Watch your application deploy automatically!

**Need help?** Check the main README.md for detailed documentation.
