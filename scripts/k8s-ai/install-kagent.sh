#!/bin/bash

# Install Kagent via Helm
# This script deploys Kagent as an in-cluster agent for AI-assisted Kubernetes operations
# Requires: kubectl, helm, OPENAI_API_KEY environment variable

set -e  # Exit on any error

echo "=== Installing Kagent via Helm ==="

# Check if required tools are installed
if ! command -v kubectl &> /dev/null; then
    echo "❌ ERROR: kubectl is not installed. Please install kubectl first."
    exit 1
fi

if ! command -v helm &> /dev/null; then
    echo "❌ ERROR: helm is not installed. Please install Helm 3+ first."
    exit 1
fi

# Check if OPENAI_API_KEY is set
if [[ -z "${OPENAI_API_KEY}" ]]; then
    echo "❌ ERROR: OPENAI_API_KEY environment variable is not set."
    echo "Please set OPENAI_API_KEY before running this script."
    echo "Example: export OPENAI_API_KEY='your-api-key-here'"
    exit 1
fi

echo "✅ Required tools (kubectl, helm) are installed"
echo "✅ OPENAI_API_KEY is set"

# Add Kagent Helm repository
echo "📦 Adding Kagent Helm repository..."
helm repo add kagent https://kubernetes-ai.github.io/helm-charts || {
    echo "⚠️  Kagent repository may already be added, continuing..."
}

# Update Helm repositories
echo "🔄 Updating Helm repositories..."
helm repo update

# Create kagent-system namespace if it doesn't exist
echo "🔧 Creating kagent-system namespace..."
kubectl create namespace kagent-system --dry-run=client -o yaml | kubectl apply -f -

# Deploy Kagent using the values file for Minikube
VALUES_FILE="./charts/kagent/values-minikube.yaml"

if [[ -f "$VALUES_FILE" ]]; then
    echo "🚀 Deploying Kagent with custom values from $VALUES_FILE..."
    helm upgrade --install kagent kagent/kagent \
        --namespace kagent-system \
        --values "$VALUES_FILE" \
        --set openai.apiKey="$OPENAI_API_KEY" \
        --wait --timeout=300s
else
    echo "⚠️  Values file $VALUES_FILE not found, deploying with default values..."
    echo "ℹ️  Consider creating $VALUES_FILE for Minikube-specific configuration."

    # Deploy with basic configuration for Minikube
    helm upgrade --install kagent kagent/kagent \
        --namespace kagent-system \
        --set openai.apiKey="$OPENAI_API_KEY" \
        --set resources.requests.cpu="100m" \
        --set resources.requests.memory="128Mi" \
        --set resources.limits.cpu="500m" \
        --set resources.limits.memory="512Mi" \
        --set affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[0].matchExpressions[0].key="kubernetes.io/os" \
        --set affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[0].matchExpressions[0].operator="In" \
        --set affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[0].matchExpressions[0].values[0]="linux" \
        --wait --timeout=300s
fi

# Verify the installation
echo "🔍 Verifying Kagent deployment..."
kubectl rollout status deployment/kagent-controller-manager --namespace kagent-system --timeout=300s

# Check if the Kagent pods are running
KAGENT_PODS=$(kubectl get pods -n kagent-system -l control-plane=controller-manager -o jsonpath='{.items[*].status.phase}' 2>/dev/null || echo "")

if [[ "$KAGENT_PODS" =~ "Running" ]]; then
    echo "✅ Kagent is deployed and running successfully"
    echo ""
    echo "Kagent is now running in the kagent-system namespace."
    echo "You can use it to analyze your cluster with commands like:"
    echo "  kubectl get pods -n kagent-system"
    echo "  kubectl logs -n kagent-system deployment/kagent-controller-manager"
    echo ""
    exit 0
else
    echo "❌ ERROR: Kagent deployment failed - pods are not in Running state"
    echo "Current pods in kagent-system namespace:"
    kubectl get pods -n kagent-system
    exit 1
fi