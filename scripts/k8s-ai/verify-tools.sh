#!/bin/bash

# Verify all Kubernetes AI tools are properly installed and configured
# Checks: Minikube connection, Helm, kubectl-ai plugin, Kagent, OPENAI_API_KEY
# Returns 0 if all checks pass, 1 if any fail

set -e  # Exit on any error

# Ensure krew is in PATH
export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"

echo "=== Verifying Kubernetes AI Tools ==="
echo ""

ALL_CHECKS_PASS=true

# Check 1: kubectl connected to Minikube
echo "🔍 CHECK 1: kubectl connected to Minikube"
if command -v kubectl &> /dev/null; then
    CLUSTER_INFO=$(kubectl cluster-info 2>&1 || echo "ERROR")
    CURRENT_CONTEXT=$(kubectl config current-context 2>/dev/null || echo "")
    if [[ "$CLUSTER_INFO" == *"is running at"* ]] && [[ "$CURRENT_CONTEXT" == *"minikube"* ]]; then
        echo "✅ PASS: kubectl is connected to Minikube"
        echo "   Current context: $CURRENT_CONTEXT"
    else
        echo "❌ FAIL: kubectl is not connected to Minikube"
        echo "   Current context: $CURRENT_CONTEXT"
        echo "   Cluster info: $CLUSTER_INFO"
        ALL_CHECKS_PASS=false
    fi
else
    echo "❌ FAIL: kubectl is not installed"
    ALL_CHECKS_PASS=false
fi
echo ""

# Check 2: Helm 3+ installed
echo "🔍 CHECK 2: Helm 3+ installed"
if command -v helm &> /dev/null; then
    HELM_VERSION=$(helm version --short 2>/dev/null || echo "ERROR")
    if [[ "$HELM_VERSION" =~ v[3-9] ]]; then
        echo "✅ PASS: Helm 3+ is installed ($HELM_VERSION)"
    else
        echo "❌ FAIL: Helm 3+ is not installed or is older version ($HELM_VERSION)"
        ALL_CHECKS_PASS=false
    fi
else
    echo "❌ FAIL: Helm is not installed"
    ALL_CHECKS_PASS=false
fi
echo ""

# Check 3: kubectl-ai plugin available
echo "🔍 CHECK 3: kubectl-ai plugin available"
if kubectl krew list 2>/dev/null | grep -q ai || command -v kubectl-ai &>/dev/null; then
    AI_HELP=$(kubectl ai --help 2>/dev/null || kubectl-ai --help 2>/dev/null || echo "ERROR")
    if [[ "$AI_HELP" != "ERROR" ]]; then
        AI_VERSION=$(kubectl ai version 2>/dev/null || kubectl-ai version 2>/dev/null || echo "unknown")
        echo "✅ PASS: kubectl-ai plugin is available ($AI_VERSION)"
    else
        echo "❌ FAIL: kubectl-ai plugin is installed but not working"
        ALL_CHECKS_PASS=false
    fi
else
    echo "❌ FAIL: kubectl-ai plugin is not installed"
    echo "   Install with: kubectl krew install ai"
    ALL_CHECKS_PASS=false
fi
echo ""

# Check 4: OPENAI_API_KEY set
echo "🔍 CHECK 4: OPENAI_API_KEY environment variable set"
if [[ -n "${OPENAI_API_KEY}" ]]; then
    echo "✅ PASS: OPENAI_API_KEY is set"
else
    echo "❌ FAIL: OPENAI_API_KEY environment variable is not set"
    echo "   Please run: export OPENAI_API_KEY='your-api-key-here'"
    ALL_CHECKS_PASS=false
fi
echo ""

# Check 5: Kagent running in cluster
echo "🔍 CHECK 5: Kagent running in cluster"
NAMESPACE_EXISTS=$(kubectl get namespace kagent-system 2>/dev/null || echo "NOT_FOUND")
if [[ "$NAMESPACE_EXISTS" != "NOT_FOUND" ]]; then
    KAGENT_PODS=$(kubectl get pods -n kagent-system 2>/dev/null || echo "ERROR")
    if [[ "$KAGENT_PODS" != "ERROR" ]] && [[ -n "$KAGENT_PODS" ]]; then
        RUNNING_COUNT=$(echo "$KAGENT_PODS" | grep -c "Running" || echo "0")
        if [[ "$RUNNING_COUNT" -gt 0 ]]; then
            echo "✅ PASS: Kagent is running in cluster (found $RUNNING_COUNT Running pods)"
        else
            echo "❌ FAIL: Kagent pods exist but are not in Running state"
            echo "   Current pod statuses:"
            echo "$KAGENT_PODS" | head -20  # Show first 20 lines
            ALL_CHECKS_PASS=false
        fi
    else
        echo "⚠️  WARNING: Kagent namespace exists but no pods found (Kagent may not be deployed yet)"
    fi
else
    echo "⚠️  WARNING: Kagent namespace (kagent-system) does not exist (Kagent not deployed yet)"
fi
echo ""

# Check 6: Minikube cluster status
echo "🔍 CHECK 6: Minikube cluster status"
if command -v minikube &> /dev/null; then
    MINIKUBE_STATUS=$(minikube status 2>/dev/null || echo "ERROR")
    if [[ "$MINIKUBE_STATUS" != "ERROR" ]] && [[ "$MINIKUBE_STATUS" == *"Running"* ]]; then
        echo "✅ PASS: Minikube cluster is running"
    else
        echo "❌ FAIL: Minikube cluster is not running properly"
        echo "   Minikube status: $MINIKUBE_STATUS"
        ALL_CHECKS_PASS=false
    fi
else
    echo "⚠️  INFO: minikube command not found (but kubectl is connected to cluster)"
fi
echo ""

# Final result
echo "==================================="
if [[ "$ALL_CHECKS_PASS" == true ]]; then
    echo "🎉 ALL CHECKS PASSED! Kubernetes AI tools are ready to use."
    echo ""
    echo "You can now use:"
    echo "- kubectl ai \"natural language query\" for AI-assisted kubectl commands"
    echo "- Kagent for cluster analysis and optimization (when deployed)"
    exit 0
else
    echo "💥 SOME CHECKS FAILED! Please address the issues above before proceeding."
    exit 1
fi