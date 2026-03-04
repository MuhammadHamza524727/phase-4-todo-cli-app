---
id: 3
title: Phase IV Kubernetes Deployment Constitution Update
stage: constitution
date: 2026-03-04
surface: agent
model: claude-sonnet-4-6
feature: none
branch: main
user: Digital_360_Computer
command: /sp.constitution
labels: ["constitution", "kubernetes", "phase-iv", "helm", "minikube", "docker", "devops"]
links:
  spec: null
  ticket: null
  adr: null
  pr: null
files:
  - .specify/memory/constitution.md
tests:
  - helm lint validation (manual)
  - pod readiness check (manual)
---

## Prompt

Update Spec-Kit Plus CONSTITUTION for Phase IV: Local Kubernetes Deployment.

Project Context:
- Application: Phase III Todo AI Chatbot
- Deployment Target: Minikube (local Kubernetes cluster)
- Containerization: Docker Desktop
- Docker AI Agent: Gordon
- Kubernetes AI Tools: kubectl-ai, Kagent
- Package Manager: Helm Charts

Rules:
- No manual coding allowed
- All infrastructure must follow spec-driven workflow
- Use Claude Code for generating Dockerfiles, Helm charts, and K8s manifests
- Use Gordon for AI-assisted Docker operations
- Use kubectl-ai and kagent for Kubernetes operations
- Frontend and backend must run as separate containers
- Deployment must support scaling (replicas)
- Use Helm charts for reproducible deployment
- Minikube only (local cluster)

Infrastructure Principles:
- Container-first architecture
- Declarative Kubernetes manifests
- Helm-based versioning
- Stateless backend services
- Database connection via environment variables
- Readiness and liveness probes required
- Resource requests/limits required

Output:
Updated constitution.md compatible with Spec-Kit Plus including Phase IV.

## Response snapshot

Updated `.specify/memory/constitution.md` from v2.0.0 → v2.1.0 (MINOR bump).

Added Phase IV sections:
- New Core Principles: Container-First Architecture, Declarative Infrastructure,
  AI-Assisted Kubernetes Operations Mandatory
- Phase IV Kubernetes Deployment Stack in Architecture Standards
- Phase IV: Kubernetes Deployment Architecture (infrastructure rules, service spec)
- AI Agent Operating Model (Gordon / kubectl-ai / Kagent / Human roles)
- Deployment Standards (Helm upgrade strategy, rollback safety policy, image management)
- Observability & Health Rules (pod status, logs, scaling, health endpoints)
- Phase IV Security Rules (Kubernetes Secrets, no hardcoded secrets)
- Phase IV Spec Mapping (specs 007–011)
- Phase IV Success Criteria (pods running, services exposed, app accessible, rollback verified)

## Outcome

- ✅ Impact: Constitution governs Phase IV cloud-native local K8s deployment workflow
- 🧪 Tests: helm lint, pod readiness, minikube service accessibility (manual validation)
- 📁 Files: .specify/memory/constitution.md (updated)
- 🔁 Next prompts: /sp.specify for spec 007 (Frontend Containerization), /sp.plan for Phase IV
- 🧠 Reflection: Phase IV adds a full DevOps governance layer; AI-agent operating model clearly
  separates Gordon (Docker), kubectl-ai (inspection), Kagent (lifecycle), and human (approval)

## Evaluation notes (flywheel)

- Failure modes observed: None
- Graders run and results (PASS/FAIL): Manual review — PASS
- Prompt variant (if applicable): N/A
- Next experiment (smallest change to try): Run /sp.specify for spec-007 frontend containerization
