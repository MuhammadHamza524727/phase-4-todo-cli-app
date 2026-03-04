---
id: 3
title: Helm Deployment Minikube Atomic Tasks
stage: tasks
date: 2026-03-04
surface: agent
model: claude-sonnet-4-6
feature: 008-helm-deployment
branch: 008-helm-deployment
user: Digital_360_Computer
command: /sp.tasks
labels: ["tasks", "helm", "kubernetes", "minikube", "phase-iv", "deployment"]
links:
  spec: specs/008-helm-deployment/spec.md
  ticket: null
  adr: null
  pr: null
files:
  - specs/008-helm-deployment/tasks.md
tests:
  - helm lint (manual — T016, T027)
  - kubectl get pods Running 1/1 (manual — T019, T030)
  - minikube service --url (manual — T031)
  - browser smoke test (manual — T032, T033)
---

## Prompt

Generate atomic TASKS for Spec-8: helm-deployment.md

Tasks:
- Create Helm chart directories
- Create values.yaml with replicas, env variables
- Create deployment.yaml for frontend and backend
- Add service.yaml for cluster access
- Add readiness/liveness probes
- Set resource requests/limits
- Test Helm install on Minikube
- Reference Spec-7 Docker images

Output: tasks.md for Spec-8

## Response snapshot

Generated `specs/008-helm-deployment/tasks.md` with 42 atomic tasks across 6 phases.

Phase breakdown:
- Phase 1 (Setup, 4 tasks): Install Helm + Minikube, create chart directories, verify images
- Phase 2 (Foundational, 6 tasks): Start Minikube, load images, rebuild frontend for cluster URL, create todo-secrets
- Phase 3 (US1 Backend, 11 tasks): Chart.yaml → values.yaml → _helpers.tpl → deployment.yaml → service.yaml → lint → dry-run → deploy → validate pods/logs/health
- Phase 4 (US2 Frontend, 12 tasks): Same chart creation pattern + NodePort service + browser e2e test
- Phase 5 (US3 Scale/Rollback, 5 tasks): Scale to 2 replicas, scale back, --atomic rollback test, history check, restore values
- Phase 6 (Polish, 4 tasks): kubectl overview, secret hygiene check, quickstart validation, git commit

Key design decisions in tasks:
- T007: Frontend image MUST be rebuilt with NEXT_PUBLIC_API_BASE_URL=http://todo-backend:8000
- T010: todo-secrets MUST be created before any helm upgrade
- T015: Backend Service name hardcoded as "todo-backend" (not {{ .Release.Name }}) for frontend DNS
- T036: --atomic flag test validates automatic rollback behavior

## Outcome

- ✅ Impact: 42 atomic tasks covering complete Helm chart creation and Minikube deployment
- 🧪 Tests: helm lint, dry-run, kubectl get pods, minikube service URL, browser e2e (manual)
- 📁 Files: specs/008-helm-deployment/tasks.md
- 🔁 Next prompts: /sp.implement for 008-helm-deployment
- 🧠 Reflection: T007 (frontend image rebuild) is the most critical non-obvious task — the Spec 007
  image has localhost:8000 baked in. Backend service hardcoded name ensures reliable DNS resolution
  from the frontend without knowing the Helm release name.

## Evaluation notes (flywheel)

- Failure modes observed: None
- Graders run and results (PASS/FAIL): Format validation (all 42 tasks follow checklist format) — PASS
- Prompt variant (if applicable): N/A
- Next experiment (smallest change to try): Run /sp.implement to generate Helm chart files
