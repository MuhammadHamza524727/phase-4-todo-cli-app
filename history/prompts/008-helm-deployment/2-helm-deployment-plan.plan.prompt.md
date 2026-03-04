---
id: 2
title: Helm Deployment on Minikube Plan
stage: plan
date: 2026-03-04
surface: agent
model: claude-sonnet-4-6
feature: 008-helm-deployment
branch: 008-helm-deployment
user: Digital_360_Computer
command: /sp.plan
labels: ["plan", "helm", "kubernetes", "minikube", "phase-iv", "deployment"]
links:
  spec: specs/008-helm-deployment/spec.md
  ticket: null
  adr: null
  pr: null
files:
  - specs/008-helm-deployment/plan.md
  - specs/008-helm-deployment/research.md
  - specs/008-helm-deployment/data-model.md
  - specs/008-helm-deployment/contracts/helm-contracts.md
  - specs/008-helm-deployment/quickstart.md
tests:
  - helm lint charts/todo-backend (manual)
  - helm lint charts/todo-frontend (manual)
  - kubectl get pods → Running 1/1 (manual)
  - minikube service todo-frontend --url (manual)
---

## Prompt

Generate PLAN for Spec-8: helm-deployment.md

Plan:
- Create helm chart folder structure
- Define values.yaml for frontend/backend
- Create deployment.yaml, service.yaml
- Include probes and resource limits
- Test Helm chart on Minikube
- Reference Spec-7 Docker images

Output: plan.md for Spec-8

## Response snapshot

Generated complete implementation plan for spec 008-helm-deployment.

Phase 0 (Research) decisions:
- Minimal 5-file chart per service (not helm create boilerplate)
- envFrom secretRef for backend (Kubernetes Secret — not in values.yaml)
- NEXT_PUBLIC_API_BASE_URL baked at Docker build time — frontend must be rebuilt for cluster URL
- Backend: ClusterIP service named "todo-backend" for reliable DNS
- Frontend: NodePort 30080
- Helm + Minikube not installed — install tasks required in tasks.md

Phase 1 (Design) artifacts:
- plan.md — constitution check (all 8 gates PASS), implementation sequence
- research.md — 8 resolved decisions including tooling gap
- data-model.md — complete chart structure with template YAML designs
- contracts/helm-contracts.md — 9 contracts (lint, deploy, rollback, scale, dry-run)
- quickstart.md — full operator runbook with troubleshooting

## Outcome

- ✅ Impact: Complete Helm deployment plan for both services on Minikube
- 🧪 Tests: helm lint, kubectl get pods, minikube service URL, browser e2e (manual)
- 📁 Files: plan.md, research.md, data-model.md, contracts/helm-contracts.md, quickstart.md
- 🔁 Next prompts: /sp.tasks for 008-helm-deployment, then /sp.implement
- 🧠 Reflection: Critical insight — frontend NEXT_PUBLIC_API_BASE_URL baked at build time requires
  a separate rebuild step for cluster deployment. Backend service hardcoded as "todo-backend"
  (not {{ .Release.Name }}) so frontend DNS works reliably.

## Evaluation notes (flywheel)

- Failure modes observed: Helm/Minikube not installed — surfaced in research and plan
- Graders run and results (PASS/FAIL): Constitution check — all 8 gates PASS
- Prompt variant (if applicable): N/A
- Next experiment (smallest change to try): Run /sp.tasks to generate task list
