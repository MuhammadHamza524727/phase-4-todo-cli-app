# Operational Workflow Contracts: Kubernetes AI Ops

**Feature**: 009-kubernetes-ai-ops
**Date**: 2026-03-04

## Overview

This feature has no traditional API contracts (no REST endpoints or data models are created). Instead, the contracts define the **operational workflows** — the expected input/output patterns for AI-assisted Kubernetes operations.

## Workflow 1: Natural Language Deployment

**Trigger**: Operator issues a deployment instruction in natural language
**Tool**: kubectl-ai

```
Input:  "deploy the todo backend using helm chart in charts/todo-backend"
Output: Generated command displayed for confirmation
        → helm upgrade --install todo-backend ./charts/todo-backend --values ./charts/todo-backend/values.yaml
Action: Operator confirms → command executes
Result: Pod reaches Running 1/1 READY within 120s
```

**Variations**:
- "deploy todo frontend" → `helm upgrade --install todo-frontend ./charts/todo-frontend ...`
- "deploy backend with 2 replicas" → `helm upgrade --install ... --set replicaCount=2`
- "rollback the backend to previous version" → `helm rollback todo-backend 1`

## Workflow 2: Pod Status Monitoring

**Trigger**: Operator asks about pod health
**Tool**: kubectl-ai

```
Input:  "are all pods healthy?"
Output: Human-readable summary (not raw YAML):
        ┌─────────────────────────────┬─────────┬──────────┬─────┐
        │ Pod                         │ Status  │ Restarts │ Age │
        ├─────────────────────────────┼─────────┼──────────┼─────┤
        │ todo-backend-abc123-xyz     │ Running │ 0        │ 2h  │
        │ todo-frontend-def456-uvw   │ Running │ 0        │ 2h  │
        └─────────────────────────────┴─────────┴──────────┴─────┘
        All pods healthy ✓
```

**Variations**:
- "why is the backend crashing?" → Retrieves logs + events, summarizes root cause
- "show resource usage" → `kubectl top pods` formatted as readable table
- "show backend logs" → `kubectl logs <pod-name>` with AI summary

## Workflow 3: Scaling Operations

**Trigger**: Operator requests replica change
**Tool**: kubectl-ai

```
Input:  "scale the todo backend to 3 replicas"
Output: Generated command displayed for confirmation
        → kubectl scale deployment/todo-backend --replicas=3
Action: Operator confirms → command executes
Result: 3 pods reach Running state within 60s
Post:   AI tool reports final replica count and pod status
```

**Safety rules**:
- Scale to 0 → Warning: "This will make the service unavailable. Confirm?"
- Scale above 5 on Minikube → Warning: "Minikube may have insufficient resources"

## Workflow 4: Cluster Optimization

**Trigger**: Operator requests resource analysis
**Tool**: Kagent

```
Input:  "analyze resource usage and suggest optimizations"
Output: Optimization report:

        Resource Analysis for namespace: default
        ─────────────────────────────────────────

        todo-backend:
          CPU:    requested 200m / limit 1000m / actual ~50m
          Memory: requested 256Mi / limit 1Gi / actual ~180Mi
          → Recommendation: Reduce CPU limit to 500m (50% savings)

        todo-frontend:
          CPU:    requested 100m / limit 500m / actual ~30m
          Memory: requested 128Mi / limit 512Mi / actual ~100Mi
          → Recommendation: No changes needed (within acceptable range)
```

**Action flow**:
1. Kagent analyzes → presents recommendations
2. Operator approves a recommendation
3. Kagent generates the specific `values.yaml` change or `kubectl` command
4. Operator confirms execution

## Workflow 5: Troubleshooting

**Trigger**: Operator encounters an issue and asks for help
**Tool**: kubectl-ai

```
Input:  "the backend pod keeps crashing, help me debug"
Output: Diagnostic flow:
        1. Retrieved pod events: ImagePullBackOff → image not found
        2. Checked image: todo-backend:latest not in Minikube cache
        3. Suggested fix: Run `minikube image load todo-backend:latest`
```

**Error taxonomy**:
- `CrashLoopBackOff` → Check logs for application errors
- `ImagePullBackOff` → Check image name/tag and pull policy
- `Pending` → Check resource availability and node capacity
- `OOMKilled` → Increase memory limits in values.yaml
