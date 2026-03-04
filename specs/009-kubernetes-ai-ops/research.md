# Research: Kubernetes AI-Assisted Operations

**Feature**: 009-kubernetes-ai-ops
**Date**: 2026-03-04

## Research Task 1: kubectl-ai Installation and Configuration

**Decision**: Use kubectl-ai as a kubectl plugin installed via Krew package manager.

**Rationale**: kubectl-ai (github.com/sozercan/kubectl-ai) is the most mature kubectl AI plugin. It translates natural language to kubectl commands using OpenAI GPT models. Krew is the official kubectl plugin manager (CNCF project), making it the standard installation path.

**Alternatives considered**:
- **k8sgpt**: Focuses on cluster diagnostics/analysis rather than command generation. Better for troubleshooting but doesn't cover deployment/scaling via natural language.
- **kopilot**: Lighter weight but less mature and fewer features than kubectl-ai.
- **Manual kubectl**: No AI assistance — requires memorizing kubectl syntax. Rejected per constitution mandate.

**Key findings**:
- Installation: `kubectl krew install ai` (requires Krew installed first)
- Alternative install: Download binary from GitHub releases
- Requires `OPENAI_API_KEY` environment variable (or `AZURE_OPENAI_ENDPOINT` for Azure)
- Supports OpenAI GPT-4, GPT-3.5-turbo models
- Operates in suggest-then-confirm mode by default (`--require-confirmation` flag)
- Can target specific namespace with `--namespace` flag
- Supports `--temperature` for controlling creativity of suggestions

## Research Task 2: Kagent Installation and Deployment Model

**Decision**: Use Kagent as a Kubernetes-native AI agent deployed in-cluster via Helm, with CLI access for operators.

**Rationale**: Kagent (kagent.dev) is a Kubernetes-native AI agent platform that runs as an in-cluster operator. It provides deeper cluster analysis capabilities than kubectl-ai, including resource optimization recommendations and autonomous monitoring. Deploying in-cluster gives it direct access to cluster metrics and events.

**Alternatives considered**:
- **k8sgpt-operator**: Provides in-cluster analysis but lacks the agentic optimization capabilities of Kagent.
- **Kubecost**: Focuses on cost optimization but is not AI-driven for general operations.
- **Standalone CLI only**: Would work but loses the continuous monitoring capability that in-cluster deployment provides.

**Key findings**:
- Deployment: Helm chart installation into the Minikube cluster
- Requires `OPENAI_API_KEY` for AI backend
- Provides both in-cluster agent (for monitoring) and CLI interface (for ad-hoc queries)
- Can analyze resource utilization and suggest right-sizing
- Supports custom analysis prompts for domain-specific optimization
- RBAC: Requires read access to pods, deployments, services, events, metrics

## Research Task 3: Confirm-Before-Execute Safety Model

**Decision**: All state-changing AI-generated commands require operator confirmation. Read-only queries execute immediately.

**Rationale**: The constitution mandates that AI tools operate in suggest-then-confirm mode. This prevents accidental destructive operations while keeping read-only monitoring fast and frictionless.

**Alternatives considered**:
- **Full auto-execute**: Rejected — too risky for state-changing operations.
- **Confirm everything**: Rejected — adds friction to read-only queries with no safety benefit.
- **Dry-run mode only**: Rejected — useful for testing but operators need to actually execute commands.

**Key findings**:
- kubectl-ai: `--require-confirmation` flag (default behavior)
- Kagent: Confirmation built into agent workflow for mutations
- Destructive commands (delete, scale-to-zero) get additional warning level
- Read-only commands (get, describe, logs, top) bypass confirmation

## Research Task 4: Integration with Existing Helm Charts from Spec-8

**Decision**: AI tools interact with existing Helm releases (`todo-backend`, `todo-frontend`) via standard Helm and kubectl commands — no chart modifications needed.

**Rationale**: The Helm charts from Spec-8 are already deployed. kubectl-ai and Kagent operate on the running cluster state, not on chart source files. This means Spec-9 adds an operational layer on top of Spec-8 without modifying any existing artifacts.

**Alternatives considered**:
- **Custom Helm plugin**: Would require writing a Helm AI plugin. Over-engineered for local Minikube use.
- **GitOps with AI**: ArgoCD/Flux with AI-driven commits. Out of scope for Phase IV (local only).

**Key findings**:
- Helm releases: `todo-backend` and `todo-frontend` (from Spec-8)
- Charts location: `charts/todo-backend/`, `charts/todo-frontend/`
- kubectl-ai can generate `helm upgrade` commands from natural language
- Kagent can read Helm release state for optimization analysis
- No changes to existing Helm chart files required

## Research Task 5: Example Commands Coverage

**Decision**: Provide 12+ example commands organized by operational category (deploy, monitor, scale, troubleshoot, optimize).

**Rationale**: The spec requires at least 10 distinct scenarios (SC-006). Organizing by category helps operators find relevant examples quickly. Each example includes the natural language input, the generated command, and expected output.

**Key categories and example count**:
1. Deployment (3 examples): install, upgrade, rollback
2. Monitoring (3 examples): pod status, logs, resource usage
3. Scaling (2 examples): scale up, scale down
4. Troubleshooting (2 examples): crash diagnosis, event inspection
5. Optimization (2 examples): resource analysis, right-sizing recommendations
