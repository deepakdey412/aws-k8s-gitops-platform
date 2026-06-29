#!/usr/bin/env bash
# ==============================================================================
# scripts/verify-cluster.sh
# Verifies the Kubernetes cluster is healthy by checking node status,
# pod health across all namespaces, and key system components.
#
# Usage:
#   ./scripts/verify-cluster.sh [path/to/kubeconfig]
#
# If no kubeconfig path is provided, defaults to kubernetes/kubeconfig
# ==============================================================================

set -euo pipefail

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default kubeconfig path
KUBECONFIG_PATH="${1:-kubernetes/kubeconfig}"

echo "======================================================================"
echo "Kubernetes Cluster Verification"
echo "======================================================================"
echo ""

# Check if kubeconfig exists
if [ ! -f "$KUBECONFIG_PATH" ]; then
    echo -e "${RED}ERROR: Kubeconfig not found at $KUBECONFIG_PATH${NC}"
    echo "Please provide the correct path as an argument:"
    echo "  ./scripts/verify-cluster.sh /path/to/kubeconfig"
    exit 1
fi

export KUBECONFIG="$KUBECONFIG_PATH"
echo -e "${GREEN}✓${NC} Using kubeconfig: $KUBECONFIG_PATH"
echo ""

# Check kubectl connectivity
echo "--- Checking cluster connectivity ---"
if kubectl cluster-info &>/dev/null; then
    echo -e "${GREEN}✓${NC} Cluster API server is reachable"
    kubectl cluster-info
else
    echo -e "${RED}✗${NC} Failed to connect to cluster API server"
    exit 1
fi
echo ""

# Check nodes
echo "--- Checking cluster nodes ---"
NODE_COUNT=$(kubectl get nodes --no-headers | wc -l)
READY_COUNT=$(kubectl get nodes --no-headers | grep -c " Ready" || true)

if [ "$NODE_COUNT" -eq 0 ]; then
    echo -e "${RED}✗${NC} No nodes found in the cluster"
    exit 1
elif [ "$READY_COUNT" -eq "$NODE_COUNT" ]; then
    echo -e "${GREEN}✓${NC} All $NODE_COUNT nodes are Ready"
else
    echo -e "${YELLOW}⚠${NC}  Only $READY_COUNT of $NODE_COUNT nodes are Ready"
fi

kubectl get nodes -o wide
echo ""

# Check kube-system pods
echo "--- Checking kube-system pods ---"
KUBE_SYSTEM_PODS=$(kubectl get pods -n kube-system --no-headers | wc -l)
KUBE_SYSTEM_RUNNING=$(kubectl get pods -n kube-system --no-headers | grep -c "Running\|Completed" || true)

if [ "$KUBE_SYSTEM_RUNNING" -eq "$KUBE_SYSTEM_PODS" ]; then
    echo -e "${GREEN}✓${NC} All $KUBE_SYSTEM_PODS kube-system pods are healthy"
else
    echo -e "${YELLOW}⚠${NC}  Only $KUBE_SYSTEM_RUNNING of $KUBE_SYSTEM_PODS kube-system pods are healthy"
fi

kubectl get pods -n kube-system
echo ""

# Check Calico
echo "--- Checking Calico CNI ---"
CALICO_NODES=$(kubectl get pods -n kube-system -l k8s-app=calico-node --no-headers | wc -l || echo "0")
CALICO_CONTROLLERS=$(kubectl get pods -n kube-system -l k8s-app=calico-kube-controllers --no-headers | wc -l || echo "0")

if [ "$CALICO_NODES" -gt 0 ] && [ "$CALICO_CONTROLLERS" -gt 0 ]; then
    echo -e "${GREEN}✓${NC} Calico CNI is running ($CALICO_NODES calico-node pods, $CALICO_CONTROLLERS controller pods)"
else
    echo -e "${RED}✗${NC} Calico CNI not found or not healthy"
fi

kubectl get pods -n kube-system -l k8s-app=calico-node
kubectl get pods -n kube-system -l k8s-app=calico-kube-controllers
echo ""

# Check Argo CD (if installed)
echo "--- Checking Argo CD ---"
if kubectl get namespace argocd &>/dev/null; then
    ARGOCD_PODS=$(kubectl get pods -n argocd --no-headers | wc -l)
    ARGOCD_RUNNING=$(kubectl get pods -n argocd --no-headers | grep -c "Running" || true)
    
    if [ "$ARGOCD_RUNNING" -eq "$ARGOCD_PODS" ]; then
        echo -e "${GREEN}✓${NC} Argo CD is running (all $ARGOCD_PODS pods healthy)"
    else
        echo -e "${YELLOW}⚠${NC}  Only $ARGOCD_RUNNING of $ARGOCD_PODS Argo CD pods are healthy"
    fi
    
    kubectl get pods -n argocd
    echo ""
    
    # Display Argo CD service
    echo "--- Argo CD Service ---"
    kubectl get svc argocd-server -n argocd
else
    echo -e "${YELLOW}⚠${NC}  Argo CD namespace not found (not installed or not yet deployed)"
fi
echo ""

# Summary
echo "======================================================================"
echo "Verification Summary"
echo "======================================================================"
echo -e "Nodes:        ${GREEN}$READY_COUNT/$NODE_COUNT Ready${NC}"
echo -e "kube-system:  ${GREEN}$KUBE_SYSTEM_RUNNING/$KUBE_SYSTEM_PODS Healthy${NC}"

if kubectl get namespace argocd &>/dev/null; then
    echo -e "Argo CD:      ${GREEN}$ARGOCD_RUNNING/$ARGOCD_PODS Running${NC}"
else
    echo -e "Argo CD:      ${YELLOW}Not Installed${NC}"
fi

echo ""
if [ "$READY_COUNT" -eq "$NODE_COUNT" ] && [ "$KUBE_SYSTEM_RUNNING" -eq "$KUBE_SYSTEM_PODS" ]; then
    echo -e "${GREEN}✓ Cluster verification PASSED${NC}"
    exit 0
else
    echo -e "${YELLOW}⚠ Cluster verification completed with warnings${NC}"
    exit 0
fi
