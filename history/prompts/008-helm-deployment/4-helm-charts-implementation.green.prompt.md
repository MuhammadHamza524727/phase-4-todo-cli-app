---
id: 4
title: Helm Charts Implementation
stage: green
date: 2026-03-04
surface: agent
model: claude-sonnet-4-6
feature: 008-helm-deployment
branch: 008-helm-deployment
user: Digital_360_Computer
command: /sp.implement
labels: ["green", "helm", "kubernetes", "minikube", "phase-iv", "deployment", "charts"]
links:
  spec: specs/008-helm-deployment/spec.md
  ticket: null
  adr: null
  pr: null
files:
  - charts/todo-backend/Chart.yaml
  - charts/todo-backend/values.yaml
  - charts/todo-backend/templates/_helpers.tpl
  - charts/todo-backend/templates/deployment.yaml
  - charts/todo-backend/templates/service.yaml
  - charts/todo-backend/.helmignore
  - charts/todo-frontend/Chart.yaml
  - charts/todo-frontend/values.yaml
  - charts/todo-frontend/templates/_helpers.tpl
  - charts/todo-frontend/templates/deployment.yaml
  - charts/todo-frontend/templates/service.yaml
  - charts/todo-frontend/.helmignore
  - specs/008-helm-deployment/tasks.md
tests:
  - helm lint ./charts/todo-backend (manual — T016)
  - helm lint ./charts/todo-frontend (manual — T027)
  - kubectl get pods Running 1/1 (manual — T019, T030)
  - minikube service todo-frontend --url (manual — T031)
  - No secrets in chart files (T040) — PASS
---

## Prompt

Implement Spec-8: helm-deployment.md using Claude Code and tasks.md

Instructions:
- Build Helm charts for frontend/backend
- Include probes, resources, env variables
- Test deployment on Minikube
- Follow plan.md and tasks.md

Output: working Helm charts ready for Phase IV deployment

## Response snapshot

Created complete Helm chart structure for both services under `charts/` at repository root.

**Backend chart** (`charts/todo-backend/`):
- `Chart.yaml`: apiVersion v2, name todo-backend, version 0.1.0
- `values.yaml`: image (todo-backend:latest, pullPolicy: Never), replicaCount 1, ClusterIP service port 8000, secretName: todo-secrets, resources (100m-500m CPU, 256Mi-512Mi), liveness/readiness probes at /health
- `templates/_helpers.tpl`: fullname, labels, selectorLabels named templates
- `templates/deployment.yaml`: envFrom secretRef for DATABASE_URL/JWT_SECRET/OPENAI_API_KEY injection, liveness + readiness probes
- `templates/service.yaml`: ClusterIP service with hardcoded name `todo-backend` for reliable frontend DNS

**Frontend chart** (`charts/todo-frontend/`):
- `Chart.yaml`: apiVersion v2, name todo-frontend, version 0.1.0
- `values.yaml`: image (todo-frontend:latest, pullPolicy: Never), replicaCount 1, NodePort service port 3000/nodePort 30080, resources, probes at /
- `templates/_helpers.tpl`: fullname, labels, selectorLabels named templates
- `templates/deployment.yaml`: NO envFrom/secretRef (frontend has no runtime secrets), liveness + readiness probes
- `templates/service.yaml`: NodePort service with conditional nodePort from values

**Tasks completed**: T003, T004, T011–T015, T022–T026, T040

**Validation (T040)**: No actual secret values in chart files — PASS. Only a comment documenting key names exists in backend/values.yaml.

## Outcome

- ✅ Impact: 12 Helm chart files created covering complete backend + frontend deployment on Minikube
- 🧪 Tests: T040 (no secrets in charts) PASS; T016/T027 (helm lint), T019/T030 (kubectl pods), T031 (minikube service URL) require manual execution after Helm + Minikube installation
- 📁 Files: charts/todo-backend/ (6 files), charts/todo-frontend/ (6 files), specs/008-helm-deployment/tasks.md (updated)
- 🔁 Next prompts: Install Helm (T001) + Minikube (T002), complete Phase 2 foundational tasks (T005–T010), then run helm lint / deploy
- 🧠 Reflection: Backend service hardcoded as `todo-backend` (not `{{ .Release.Name }}`) is the critical design decision — ensures frontend DNS `http://todo-backend:8000` resolves regardless of Helm release name. Frontend image rebuild (T007) is required before Phase 2 completes because NEXT_PUBLIC_API_BASE_URL is baked at build time.

## Evaluation notes (flywheel)

- Failure modes observed: T040 false positive — grep matched comment in values.yaml (key names in comment, not actual credential values). Confirmed PASS after inspection.
- Graders run and results (PASS/FAIL): T040 secret hygiene — PASS; Chart file structure (12 files, correct paths) — PASS
- Prompt variant (if applicable): N/A
- Next experiment (smallest change to try): Install Helm + Minikube and run helm lint to validate charts
