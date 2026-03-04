---
id: 1
title: Helm Deployment on Minikube Spec
stage: spec
date: 2026-03-04
surface: agent
model: claude-sonnet-4-6
feature: 008-helm-deployment
branch: 008-helm-deployment
user: Digital_360_Computer
command: /sp.specify
labels: ["spec", "helm", "kubernetes", "minikube", "phase-iv", "deployment"]
links:
  spec: specs/008-helm-deployment/spec.md
  ticket: null
  adr: null
  pr: null
files:
  - specs/008-helm-deployment/spec.md
  - specs/008-helm-deployment/checklists/requirements.md
tests:
  - helm lint charts/todo-backend (manual)
  - helm lint charts/todo-frontend (manual)
  - kubectl get pods → Running 1/1 (manual)
  - minikube service todo-frontend-svc --url (manual)
---

## Prompt

Generate Spec-Kit Plus SPEC for Spec-8: helm-deployment.md

Include:
- Helm charts for frontend and backend deployment
- Configurable replicas, ports, env variables
- Deploy Phase III Todo Chatbot on Minikube
- Include readiness/liveness probes
- Reference Docker images from Spec-7
- Use Helm best practices

Output: helm-deployment.md

## Response snapshot

Created `specs/008-helm-deployment/spec.md` on branch `008-helm-deployment`.

Spec covers three user stories:
- P1: Deploy backend via Helm (todo-backend chart, ClusterIP, health probes, K8s Secret)
- P2: Deploy frontend via Helm (todo-frontend chart, NodePort, browser accessible)
- P3: Scale and reconfigure via Helm values.yaml (replicas, resource limits, --atomic rollback)

16 functional requirements (FR-001 to FR-016), 7 key entities, 7 success criteria.
All checklist items pass — no NEEDS CLARIFICATION markers. Spec ready for /sp.plan.

Key constraints captured:
- imagePullPolicy: Never (Spec 007 dependency)
- K8s Secret for all sensitive values (constitution compliance)
- NEXT_PUBLIC_API_BASE_URL (confirmed from .env, not NEXT_PUBLIC_API_URL)

## Outcome

- ✅ Impact: Spec defines full Helm chart deployment scope for Phase IV Minikube cluster
- 🧪 Tests: helm lint, kubectl get pods, minikube service URL, end-to-end app access (manual)
- 📁 Files: specs/008-helm-deployment/spec.md, checklists/requirements.md
- 🔁 Next prompts: /sp.plan for 008-helm-deployment, then /sp.tasks
- 🧠 Reflection: Captured NEXT_PUBLIC_API_BASE_URL (not API_URL) from .env file — important for
  frontend chart values.yaml. K8s Secret pattern enforced via FR-009 for constitution compliance.

## Evaluation notes (flywheel)

- Failure modes observed: None
- Graders run and results (PASS/FAIL): Checklist validation — all PASS
- Prompt variant (if applicable): N/A
- Next experiment (smallest change to try): Run /sp.plan for 008-helm-deployment
