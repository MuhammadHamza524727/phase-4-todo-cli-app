#!/bin/bash

# Automated health check for Todo Chatbot deployment
# Checks pod status, resource usage, Helm releases, and system events
# Returns 0 if healthy, 1 if issues found

set -e  # Exit on any error

echo "=== Todo Chatbot Health Check ==="
echo ""

HEALTHY=true

# Check 1: All pods in Running state
echo "🔍 CHECK 1: Pod Status"
PODS_OUTPUT=$(kubectl get pods -A 2>/dev/null || echo "ERROR")
if [[ "$PODS_OUTPUT" == "ERROR" ]]; then
    echo "❌ FAIL: Cannot connect to Kubernetes cluster"
    HEALTHY=false
else
    # Get all pods related to our application
    APP_PODS=$(kubectl get pods --all-namespaces -o wide --no-headers 2>/dev/null | grep -E "(todo|kagent)" || echo "")

    if [[ -z "$APP_PODS" ]]; then
        echo "⚠️  WARNING: No todo or kagent pods found in any namespace"
        # Check all pods in default namespace
        DEFAULT_PODS=$(kubectl get pods -n default --no-headers 2>/dev/null || echo "")
        if [[ -n "$DEFAULT_PODS" ]]; then
            echo "   Found pods in default namespace:"
            echo "$DEFAULT_PODS"
        else
            echo "   No pods found in default namespace either"
        fi
    else
        echo "   Found application pods:"
        echo "$APP_PODS"

        # Check for any non-Running pods
        NON_RUNNING=$(echo "$APP_PODS" | grep -v "Running" | grep -v "Completed" || echo "")
        if [[ -n "$NON_RUNNING" ]]; then
            echo "❌ FAIL: Some pods are not Running:"
            echo "$NON_RUNNING"
            HEALTHY=false
        else
            echo "✅ PASS: All application pods are Running"
        fi

        # Check for CrashLoopBackOff
        CRASHING_PODS=$(echo "$APP_PODS" | grep "CrashLoopBackOff" || echo "")
        if [[ -n "$CRASHING_PODS" ]]; then
            echo "❌ FAIL: Some pods are in CrashLoopBackOff state:"
            echo "$CRASHING_PODS"
            HEALTHY=false
        else
            echo "✅ PASS: No pods in CrashLoopBackOff state"
        fi

        # Check readiness (pods with 0/1 ready or other non-ready states)
        UNREADY_PODS=$(echo "$APP_PODS" | grep -v "1/1" | grep -v "2/2" | grep -v "0/0" | grep -v "Completed" || echo "")
        if [[ -n "$UNREADY_PODS" ]]; then
            echo "❌ FAIL: Some pods are not Ready:"
            echo "$UNREADY_PODS"
            HEALTHY=false
        else
            echo "✅ PASS: All pods are Ready"
        fi
    fi
fi
echo ""

# Check 2: Helm releases status
echo "🔍 CHECK 2: Helm Releases Status"
if command -v helm &> /dev/null; then
    HELM_RELEASES=$(helm list --all-namespaces 2>/dev/null || echo "ERROR")
    if [[ "$HELM_RELEASES" == "ERROR" ]]; then
        echo "❌ FAIL: Cannot connect to Helm"
        HEALTHY=false
    else
        echo "   Helm releases:"
        echo "$HELM_RELEASES"

        # Check for any releases not in deployed state
        UNDEPLOYED=$(echo "$HELM_RELEASES" | grep -v "NAME" | grep -v "deployed" | grep -v "^$" || echo "")
        if [[ -n "$UNDEPLOYED" ]]; then
            echo "❌ FAIL: Some Helm releases are not in deployed state:"
            echo "$UNDEPLOYED"
            HEALTHY=false
        else
            echo "✅ PASS: All Helm releases are deployed"
        fi
    fi
else
    echo "⚠️  WARNING: Helm not installed, skipping Helm release check"
fi
echo ""

# Check 3: Resource usage (if metrics-server is available)
echo "🔍 CHECK 3: Resource Usage"
TOP_OUTPUT=$(kubectl top pods --all-namespaces 2>/dev/null || echo "ERROR - metrics-server may not be enabled")
if [[ "$TOP_OUTPUT" == "ERROR - metrics-server may not be enabled" ]]; then
    echo "⚠️  WARNING: Cannot get resource usage - metrics-server may not be enabled"
    echo "   To enable: minikube addons enable metrics-server"
else
    echo "   Resource usage:"
    echo "$TOP_OUTPUT"

    # Check for any pods using excessive resources
    HIGH_CPU=$(echo "$TOP_OUTPUT" | awk 'NR>1 {gsub(/mi/, "", $2); gsub(/%/,"",$3); if($3+0 > 90) print $0}' || echo "")
    if [[ -n "$HIGH_CPU" ]]; then
        echo "⚠️  INFO: Some pods have high CPU usage (>90%):"
        echo "$HIGH_CPU"
    fi

    HIGH_MEMORY=$(echo "$TOP_OUTPUT" | awk 'NR>1 {gsub(/mi/, "", $2); gsub(/%/,"",$4); if($4+0 > 90) print $0}' || echo "")
    if [[ -n "$HIGH_MEMORY" ]]; then
        echo "⚠️  INFO: Some pods have high memory usage (>90%):"
        echo "$HIGH_MEMORY"
    fi
fi
echo ""

# Check 4: Recent events for OOMKilled and other issues
echo "🔍 CHECK 4: Recent Events (OOMKilled, etc.)"
EVENTS_OUTPUT=$(kubectl get events --all-namespaces --field-selector=type!=Normal --sort-by='.lastTimestamp' --limit=20 2>/dev/null || echo "ERROR")
if [[ "$EVENTS_OUTPUT" == "ERROR" ]]; then
    echo "⚠️  WARNING: Cannot get events from cluster"
else
    # Look for OOMKilled events
    OOM_EVENTS=$(echo "$EVENTS_OUTPUT" | grep -i "oomkilled" || echo "")
    if [[ -n "$OOM_EVENTS" ]]; then
        echo "❌ FAIL: Found OOMKilled events:"
        echo "$OOM_EVENTS"
        HEALTHY=false
    else
        echo "✅ PASS: No OOMKilled events found"
    fi

    # Look for other concerning events
    OTHER_CONCERNING=$(echo "$EVENTS_OUTPUT" | grep -i -E "(failed|error|unhealthy|backoff|evicted|terminated)" || echo "")
    if [[ -n "$OTHER_CONCERNING" ]]; then
        echo "⚠️  INFO: Found other potentially concerning events:"
        echo "$OTHER_CONCERNING"
    else
        echo "✅ PASS: No concerning events found in recent history"
    fi
fi
echo ""

# Check 5: Minikube cluster status
echo "🔍 CHECK 5: Minikube Cluster Status"
if command -v minikube &> /dev/null; then
    MINIKUBE_STATUS=$(minikube status 2>/dev/null || echo "ERROR")
    if [[ "$MINIKUBE_STATUS" == "ERROR" ]]; then
        echo "❌ FAIL: Cannot get Minikube status"
        HEALTHY=false
    else
        if [[ "$MINIKUBE_STATUS" == *"Running"* ]]; then
            echo "✅ PASS: Minikube cluster is running"
            # Get detailed status
            echo "   Minikube status details:"
            echo "$MINIKUBE_STATUS"
        else
            echo "❌ FAIL: Minikube cluster is not running properly"
            echo "$MINIKUBE_STATUS"
            HEALTHY=false
        fi
    fi
else
    echo "⚠️  INFO: minikube command not found"
fi
echo ""

# Final result
echo "==================================="
if [[ "$HEALTHY" == true ]]; then
    echo "🎉 HEALTHY! All checks passed. Todo Chatbot deployment is in good condition."
    exit 0
else
    echo "🚨 UNHEALTHY! Some issues were detected. Please address the failures above."
    exit 1
fi