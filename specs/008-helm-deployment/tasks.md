---

description: "Task list for Helm Deployment on Minikube (Spec 008)"

---

# Tasks: Helm Deployment on Minikube

**Input**: Design documents from `/specs/008-helm-deployment/`
**Prerequisites**: plan.md ✅, spec.md ✅, research.md ✅, data-model.md ✅, contracts/ ✅, quickstart.md ✅

**Tests**: Manual validation only (helm lint, kubectl get pods, browser smoke test).

**Organization**: Tasks grouped by user story for independent implementation and testing.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2, US3)

---

## Phase 1: Setup (Tooling + Chart Directory Initialization)

**Purpose**: Install required tooling and create the Helm chart directory skeleton.

- [x] T001 Install Helm 3+ on Windows — run `choco install kubernetes-helm` or `winget install Helm.Helm`, then verify with `helm version`
- [x] T002 Install Minikube on Windows — run `choco install minikube` or `winget install Kubernetes.minikube`, then verify with `minikube version`
- [x] T003 Create Helm chart directory structure: `charts/todo-backend/templates/` and `charts/todo-frontend/templates/` at repository root
- [x] T004 [P] Verify Docker images are available: run `docker images | grep todo` — confirm `todo-backend:latest` and `todo-frontend:latest` exist (prerequisite from Spec 007)

---

## Phase 2: Foundational (Blocking Prerequisites for All User Stories)

**Purpose**: Start Minikube, load images, and create Kubernetes Secret — MUST complete before any chart deployment.

**⚠️ CRITICAL**: No Helm deployment can succeed until this phase is complete.

- [ ] T005 Start Minikube with adequate resources: run `minikube start --cpus 2 --memory 4096 --driver docker` — confirm `minikube status` shows `host: Running`
- [ ] T006 Load backend image into Minikube: run `minikube image load todo-backend:latest` — confirm exit code 0
- [ ] T007 Rebuild frontend image with cluster backend URL: run `docker build --build-arg NEXT_PUBLIC_API_BASE_URL=http://todo-backend:8000 -t todo-frontend:latest ./frontend` — this is required because NEXT_PUBLIC_* vars are baked at build time in Next.js
- [ ] T008 Load rebuilt frontend image into Minikube: run `minikube image load todo-frontend:latest` — confirm exit code 0
- [ ] T009 Validate both images in Minikube cache: run `minikube image ls | grep todo` — confirm both `todo-backend:latest` and `todo-frontend:latest` appear
- [ ] T010 Create Kubernetes Secret with all backend runtime secrets: run `kubectl create secret generic todo-secrets --from-literal=DATABASE_URL="<value-from-.env>" --from-literal=JWT_SECRET="<value-from-.env>" --from-literal=OPENAI_API_KEY="<value-from-.env>"` — confirm `kubectl get secret todo-secrets` shows the secret

**Checkpoint**: Minikube running, images loaded, secret created — user story work can begin.

---

## Phase 3: User Story 1 — Deploy Backend Service via Helm (Priority: P1) 🎯 MVP

**Goal**: Create a complete, working Helm chart for the backend service and deploy it to Minikube.
The backend pod MUST reach `Running 1/1` with health probes passing within 120 seconds.

**Independent Test**: `kubectl get pods -l app.kubernetes.io/name=todo-backend` → `Running 1/1`.
`kubectl exec <pod> -- curl -s http://localhost:8000/health` → `{"status":"healthy"}`.

### Implementation for User Story 1

- [x] T011 [US1] Create `charts/todo-backend/Chart.yaml` with apiVersion v2, name `todo-backend`, description, version `0.1.0`, appVersion `"0.1.0"` (see data-model.md)
- [x] T012 [US1] Create `charts/todo-backend/values.yaml` with all configurable values: image (repository: todo-backend, tag: latest, pullPolicy: Never), replicaCount: 1, service (type: ClusterIP, port: 8000, targetPort: 8000), secretName: todo-secrets, resources (requests: cpu 100m / memory 256Mi; limits: cpu 500m / memory 512Mi), livenessProbe (path: /health, initialDelaySeconds: 20, periodSeconds: 30, failureThreshold: 3), readinessProbe (path: /health, initialDelaySeconds: 15, periodSeconds: 10, failureThreshold: 3)
- [x] T013 [US1] Create `charts/todo-backend/templates/_helpers.tpl` with three named templates: `todo-backend.fullname` (release name), `todo-backend.labels` (helm.sh/chart, app.kubernetes.io/name, instance, version), `todo-backend.selectorLabels` (name + instance)
- [x] T014 [US1] Create `charts/todo-backend/templates/deployment.yaml` — Kubernetes Deployment with spec.replicas from `.Values.replicaCount`, container image from `.Values.image.repository:.Values.image.tag`, imagePullPolicy from `.Values.image.pullPolicy`, containerPort from `.Values.service.targetPort`, `envFrom.secretRef.name: {{ .Values.secretName }}` (injects DATABASE_URL/JWT_SECRET/OPENAI_API_KEY from todo-secrets), resources from `.Values.resources`, livenessProbe and readinessProbe configured from `.Values.livenessProbe` and `.Values.readinessProbe`
- [x] T015 [US1] Create `charts/todo-backend/templates/service.yaml` — Kubernetes ClusterIP Service with hardcoded `name: todo-backend` (NOT `{{ .Release.Name }}` — required for frontend DNS), port and targetPort from `.Values.service`
- [x] T016 [US1] Validate backend chart: run `helm lint ./charts/todo-backend` — confirm `1 chart(s) linted, 0 chart(s) failed` (Contract 1)
- [ ] T017 [US1] Dry-run backend chart: run `helm upgrade --install todo-backend ./charts/todo-backend --dry-run` — confirm rendered YAML shows correct image, port, secretRef, and both probes (Contract 9)
- [ ] T018 [US1] Deploy backend: run `helm upgrade --install todo-backend ./charts/todo-backend --values ./charts/todo-backend/values.yaml --wait --timeout 120s` — confirm `STATUS: deployed` (Contract 3)
- [ ] T019 [US1] Validate backend pod is Running: run `kubectl get pods -l app.kubernetes.io/name=todo-backend` — confirm `1/1 Running` with 0 restarts
- [ ] T020 [US1] Validate backend logs are clean: run `kubectl logs -l app.kubernetes.io/name=todo-backend --tail=30` — confirm no ERROR-level lines on startup
- [ ] T021 [US1] Validate backend health probe passes: run `kubectl exec <pod-name> -- curl -s http://localhost:8000/health` — confirm `{"status":"healthy"}` response

**Checkpoint**: Backend pod Running 1/1, health probe passing, no errors in logs — User Story 1 complete.

---

## Phase 4: User Story 2 — Deploy Frontend Service via Helm (Priority: P2)

**Goal**: Create a working Helm chart for the frontend service, deploy to Minikube, and confirm
the full Phase III application is accessible in the browser via `minikube service`.

**Independent Test**: `kubectl get pods -l app.kubernetes.io/name=todo-frontend` → `Running 1/1`.
`minikube service todo-frontend --url` returns a URL that loads the login page in the browser.

### Implementation for User Story 2

- [x] T022 [US2] Create `charts/todo-frontend/Chart.yaml` with apiVersion v2, name `todo-frontend`, description, version `0.1.0`, appVersion `"0.1.0"`
- [x] T023 [US2] Create `charts/todo-frontend/values.yaml` with all configurable values: image (repository: todo-frontend, tag: latest, pullPolicy: Never), replicaCount: 1, service (type: NodePort, port: 3000, targetPort: 3000, nodePort: 30080), resources (requests: cpu 100m / memory 256Mi; limits: cpu 500m / memory 512Mi), livenessProbe (path: /, initialDelaySeconds: 30, periodSeconds: 30, failureThreshold: 3), readinessProbe (path: /, initialDelaySeconds: 20, periodSeconds: 10, failureThreshold: 3), backendApiUrl: "http://todo-backend:8000" (documentation only — baked at build time)
- [x] T024 [US2] Create `charts/todo-frontend/templates/_helpers.tpl` with named templates: `todo-frontend.fullname`, `todo-frontend.labels`, `todo-frontend.selectorLabels`
- [x] T025 [US2] Create `charts/todo-frontend/templates/deployment.yaml` — Kubernetes Deployment with replicaCount, image from values, imagePullPolicy: Never, containerPort 3000, resources from values, livenessProbe (GET /) and readinessProbe (GET /) — NO envFrom/secretRef (no runtime secrets for frontend)
- [x] T026 [US2] Create `charts/todo-frontend/templates/service.yaml` — Kubernetes NodePort Service with name `todo-frontend`, port 3000, targetPort 3000, nodePort 30080 from `.Values.service.nodePort`
- [x] T027 [US2] Validate frontend chart: run `helm lint ./charts/todo-frontend` — confirm `1 chart(s) linted, 0 chart(s) failed` (Contract 2)
- [ ] T028 [US2] Dry-run frontend chart: run `helm upgrade --install todo-frontend ./charts/todo-frontend --dry-run` — confirm rendered YAML shows NodePort 30080, imagePullPolicy: Never, and both probes
- [ ] T029 [US2] Deploy frontend: run `helm upgrade --install todo-frontend ./charts/todo-frontend --values ./charts/todo-frontend/values.yaml --wait --timeout 120s` — confirm `STATUS: deployed` (Contract 4)
- [ ] T030 [US2] Validate frontend pod is Running: run `kubectl get pods -l app.kubernetes.io/name=todo-frontend` — confirm `1/1 Running` with 0 restarts
- [ ] T031 [US2] Get frontend URL: run `minikube service todo-frontend --url` — record the returned URL
- [ ] T032 [US2] Validate frontend serves login page: open the URL from T031 in browser — confirm login page loads with HTTP 200 (Contract 5)
- [ ] T033 [US2] Run end-to-end application test: log in with valid credentials, create a task, send a chat message — confirm all Phase III features work via the cluster deployment (SC-002, Contract 5)

**Checkpoint**: Frontend pod Running 1/1, login page accessible, end-to-end flow works — User Story 2 complete.

---

## Phase 5: User Story 3 — Scale and Reconfigure Deployments (Priority: P3)

**Goal**: Validate that `helm upgrade` with a changed `values.yaml` applies changes cleanly
(scale-out), and that `helm rollback` restores a previous working revision on failure.

**Independent Test**: Edit `charts/todo-backend/values.yaml` to `replicaCount: 2`, run `helm upgrade`,
confirm 2 backend pods Running. Run `helm rollback` on a bad revision and confirm recovery.

### Implementation for User Story 3

- [ ] T034 [US3] Test scale-out: edit `charts/todo-backend/values.yaml` to set `replicaCount: 2`, then run `helm upgrade todo-backend ./charts/todo-backend --values ./charts/todo-backend/values.yaml --wait` — confirm 2 backend pods `Running 1/1` within 60 seconds (SC-004, Contract 7)
- [ ] T035 [US3] Test scale-in: edit `charts/todo-backend/values.yaml` back to `replicaCount: 1`, run `helm upgrade todo-backend` — confirm 1 pod remains Running and extra pod terminates cleanly
- [ ] T036 [US3] Test rollback safety: introduce a bad image tag (`image.tag: bad-tag`) in `values.yaml` and run `helm upgrade todo-backend ./charts/todo-backend --atomic --timeout 60s` — confirm `--atomic` auto-rolls back on pod failure and the previous revision is restored (Contract 3 failure path, SC-005)
- [ ] T037 [US3] Verify rollback history: run `helm history todo-backend` — confirm revision history shows the failed upgrade as `SUPERSEDED` or `FAILED` and latest revision is `DEPLOYED` (Contract 6)
- [ ] T038 [US3] Restore values.yaml to correct state: revert any test changes to `charts/todo-backend/values.yaml` (`replicaCount: 1`, `image.tag: latest`)

**Checkpoint**: Scaling and rollback validated — User Story 3 complete.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Secret hygiene, cluster overview validation, documentation, and repository commit.

- [ ] T039 Validate all pods and services: run `kubectl get pods` and `kubectl get services` — confirm backend (ClusterIP) and frontend (NodePort) services present, all pods Running 1/1
- [x] T040 [P] Validate no secrets in chart files: inspect `charts/todo-backend/values.yaml` and `charts/todo-frontend/values.yaml` — confirm no DATABASE_URL, JWT_SECRET, or OPENAI_API_KEY values present (SC-006)
- [ ] T041 Run quickstart.md validation checklist at `specs/008-helm-deployment/quickstart.md` — check every item passes
- [ ] T042 Commit all Helm chart files: `git add charts/ && git commit -m "feat: add Helm charts for backend and frontend Minikube deployment"`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — T001/T002 can run in parallel; T003/T004 can run in parallel after tooling is installed
- **Foundational (Phase 2)**: Depends on Phase 1 — T005→T006→T007→T008→T009→T010 are sequential
- **User Story 1 (Phase 3)**: Depends on Phase 2 — T011→T015 (chart creation) can parallelize per file; T016→T021 are sequential
- **User Story 2 (Phase 4)**: Depends on US1 completion (backend ClusterIP service must exist for frontend DNS)
- **User Story 3 (Phase 5)**: Depends on US1 completion (uses backend deployment for scaling test)
- **Polish (Phase 6)**: Depends on all user stories complete

### User Story Dependencies

- **US1 (P1)**: Depends only on Foundational phase
- **US2 (P2)**: Depends on US1 completion — frontend DNS `http://todo-backend:8000` requires ClusterIP service from US1
- **US3 (P3)**: Depends on US1 completion — uses backend Helm release for scale/rollback tests

### Within User Story 1 Chart Creation

- T011 (Chart.yaml) and T012 (values.yaml) can run in parallel [P]
- T013 (_helpers.tpl), T014 (deployment.yaml), T015 (service.yaml) can run in parallel [P] after T011/T012
- T016 (lint) must follow all chart files
- T017 (dry-run) → T018 (deploy) → T019/T020/T021 (validate) are sequential

---

## Parallel Opportunities

```bash
# Phase 1 — run together:
Task: "Install Helm"        (T001)
Task: "Install Minikube"    (T002)

# Phase 1 after tooling — run together:
Task: "Create chart directories"  (T003)
Task: "Verify Docker images"      (T004)

# US1 chart file creation — run together (after T011/T012):
Task: "Create _helpers.tpl"      (T013)
Task: "Create deployment.yaml"   (T014)
Task: "Create service.yaml"      (T015)

# US2 chart file creation — run together (after T022/T023):
Task: "Create frontend _helpers.tpl"    (T024)
Task: "Create frontend deployment.yaml" (T025)
Task: "Create frontend service.yaml"    (T026)

# Phase 6 — run together:
Task: "Validate no secrets in charts"   (T040)
Task: "Run validation checklist"        (T041)
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (install Helm + Minikube)
2. Complete Phase 2: Foundational (start cluster, load images, create secret)
3. Complete Phase 3: User Story 1 (backend chart + deploy)
4. **STOP and VALIDATE**: `kubectl get pods` shows backend Running 1/1
5. Demo backend-only Helm deployment

### Incremental Delivery

1. Setup + Foundational → cluster ready
2. User Story 1 → backend deployed, health check passing (MVP)
3. User Story 2 → frontend deployed, full app accessible in browser
4. User Story 3 → scaling and rollback validated
5. Polish → charts committed, secrets validated

---

## Notes

- [P] tasks operate on different files — safe to parallelize
- [Story] labels map tasks to spec.md user stories for traceability
- T007 (frontend image rebuild) is CRITICAL — the Spec 007 image has `localhost:8000` baked in, not the cluster URL
- T010 (create todo-secrets) MUST run before any helm upgrade — pods will fail otherwise
- Backend Service name is hardcoded as `todo-backend` in templates/service.yaml (NOT `{{ .Release.Name }}`) for reliable frontend DNS
- Never commit actual secret values — T040 validates this before the commit in T042
- If NodePort 30080 conflicts, set `service.nodePort: 0` in values.yaml for auto-assignment
