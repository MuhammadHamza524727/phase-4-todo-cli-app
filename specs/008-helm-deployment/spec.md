# Feature Specification: Helm Deployment on Minikube

**Feature Branch**: `008-helm-deployment`
**Created**: 2026-03-04
**Status**: Draft
**Input**: User description: "Deploy Phase III Todo Chatbot on Minikube using Helm charts for frontend and backend with configurable replicas, ports, env variables, and readiness/liveness probes"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Deploy Backend Service via Helm (Priority: P1)

A DevOps engineer (or AI agent) needs to deploy the `todo-backend` container to the local
Minikube cluster using a Helm chart. The deployment must be reproducible, configurable via
`values.yaml`, and include health probes so Kubernetes can manage pod lifecycle automatically.
All sensitive configuration (database URL, JWT secret, API key) must be injected via a
Kubernetes Secret — not hardcoded in any chart file.

**Why this priority**: The backend is the core service. Without a running backend deployment
in the cluster, the frontend cannot connect to it. This is the prerequisite for everything else.

**Independent Test**: Run `helm upgrade --install todo-backend ./charts/todo-backend` then
`kubectl get pods` — backend pod reaches `Running` with `1/1 READY`. Calling the health
endpoint from within the cluster returns 200 OK.

**Acceptance Scenarios**:

1. **Given** the `todo-backend` Docker image is loaded in Minikube and the backend Helm chart exists, **When** `helm upgrade --install todo-backend ./charts/todo-backend` is run, **Then** the backend pod reaches `Running` state with `1/1 READY` within 120 seconds.
2. **Given** the backend pod is running, **When** a health check probe fires, **Then** the pod MUST return a healthy response — pod does not restart.
3. **Given** a required secret value is missing from the Kubernetes Secret, **When** the pod starts, **Then** the pod enters `CrashLoopBackOff` state with a descriptive error in logs — not a silent hang.
4. **Given** a running backend deployment, **When** `helm rollback todo-backend 1` is run, **Then** the previous revision is restored and the pod returns to `Running` state.

---

### User Story 2 - Deploy Frontend Service via Helm (Priority: P2)

A DevOps engineer (or AI agent) needs to deploy the `todo-frontend` container to the Minikube
cluster using a Helm chart. The frontend must be exposed via a NodePort service so it is
accessible in the browser, and it must be configured to communicate with the backend service
using the Kubernetes internal service DNS name.

**Why this priority**: The frontend depends on the backend deployment being healthy first.
Once both are deployed, the full Phase III application is accessible locally in the browser.

**Independent Test**: Run `helm upgrade --install todo-frontend ./charts/todo-frontend` then
`minikube service todo-frontend-svc --url` — the returned URL opens the Todo Chatbot login
page in the browser.

**Acceptance Scenarios**:

1. **Given** the `todo-frontend` Docker image is loaded in Minikube and the frontend Helm chart exists, **When** `helm upgrade --install todo-frontend ./charts/todo-frontend` is run, **Then** the frontend pod reaches `Running` state with `1/1 READY` within 120 seconds.
2. **Given** both frontend and backend pods are running, **When** `minikube service todo-frontend-svc --url` is run, **Then** the returned URL loads the login page in the browser.
3. **Given** the application is loaded in the browser, **When** a user logs in with valid credentials, **Then** they reach the task dashboard and can create, view, and manage tasks via the AI chatbot.
4. **Given** the frontend pod is running, **When** the readiness probe fires, **Then** the pod MUST be marked Ready only after the application is serving HTTP traffic.

---

### User Story 3 - Scale and Reconfigure Deployments via Helm (Priority: P3)

A DevOps engineer needs to update running deployments — changing replica count, resource
limits, or environment configuration — without downtime by modifying `values.yaml` and
running `helm upgrade`. Changes must be applied cleanly and pods must return to `Running`
without manual intervention.

**Why this priority**: This validates that the Helm deployment is truly declarative and
reproducible. Operators must be able to adjust capacity and config via a single file change.

**Independent Test**: Edit `values.yaml` to set `replicaCount: 2`, run `helm upgrade`, then
`kubectl get pods` — 2 backend pods show `Running`. Revert to 1 replica, confirm scale-down.

**Acceptance Scenarios**:

1. **Given** a running backend deployment with 1 replica, **When** `values.yaml` is updated to `replicaCount: 2` and `helm upgrade` is run, **Then** 2 backend pods reach `Running` state within 60 seconds.
2. **Given** a running deployment, **When** a `values.yaml` change introduces an invalid config (e.g., bad image tag), **Then** the `--atomic` flag causes automatic rollback and the previous working revision is restored.
3. **Given** a running deployment, **When** `helm upgrade` is run with no changes, **Then** no pod restarts occur and cluster state is unchanged.

---

### Edge Cases

- What happens when the backend pod fails its liveness probe repeatedly? Kubernetes MUST restart the pod automatically — the pod MUST NOT stay in a broken state indefinitely.
- What happens when `helm upgrade` is run while pods are still starting? The upgrade MUST wait for pod readiness (via `--wait` flag) before declaring success.
- What happens when Minikube runs out of disk space during image loading? The deployment MUST fail with a clear error message — no partial pod state left running.
- What happens when the Kubernetes Secret referenced in the chart does not exist? The pod MUST enter `Pending` or `CrashLoopBackOff` state with a descriptive error — not silently fail.
- What happens when `helm rollback` is run on revision 1 (no previous revision)? The command MUST return a clear error; the current deployment MUST remain intact.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The system MUST provide a Helm chart for the backend service at `charts/todo-backend/`.
- **FR-002**: The system MUST provide a Helm chart for the frontend service at `charts/todo-frontend/`.
- **FR-003**: Each Helm chart MUST include a `values.yaml` file with inline comments for every configurable value.
- **FR-004**: Each Helm chart MUST define a Kubernetes Deployment resource with configurable `replicaCount` (default: 1).
- **FR-005**: Each Helm chart MUST define a Kubernetes Service resource — NodePort for frontend, ClusterIP for backend.
- **FR-006**: Each Helm chart MUST configure a liveness probe pointing to the service health endpoint.
- **FR-007**: Each Helm chart MUST configure a readiness probe pointing to the service health/ready endpoint.
- **FR-008**: Each Helm chart MUST define CPU and memory requests and limits as configurable values in `values.yaml`.
- **FR-009**: The backend Helm chart MUST reference sensitive configuration from a Kubernetes Secret — no hardcoded secret values in any chart file or `values.yaml`.
- **FR-010**: The frontend Helm chart MUST reference the backend service URL from a configurable value in `values.yaml` (referencing the backend Kubernetes Service DNS name).
- **FR-011**: The `imagePullPolicy` MUST be set to `Never` in both charts (local Minikube images, loaded from Spec 007).
- **FR-012**: Both charts MUST pass `helm lint` without errors before deployment.
- **FR-013**: Both charts MUST be deployable via `helm upgrade --install` to the local Minikube cluster.
- **FR-014**: Both charts MUST support rollback via `helm rollback <release> <revision>`.
- **FR-015**: Both deployments MUST reach `Running` state with `1/1 READY` within 120 seconds of a `helm upgrade --install`.
- **FR-016**: The frontend service MUST be accessible via `minikube service` or port-forward after deployment.

### Key Entities

- **Backend Helm Chart** (`charts/todo-backend/`): Helm chart defining the backend Kubernetes Deployment, ClusterIP Service, and Secret reference; configurable via `values.yaml`.
- **Frontend Helm Chart** (`charts/todo-frontend/`): Helm chart defining the frontend Kubernetes Deployment, NodePort Service; configurable via `values.yaml`.
- **values.yaml (Backend)**: Configurable values including image name/tag, replica count, port, resource limits, secret name, liveness/readiness probe paths.
- **values.yaml (Frontend)**: Configurable values including image name/tag, replica count, port, backend service URL, resource limits, probe paths.
- **Kubernetes Secret** (`todo-secrets`): Holds `DATABASE_URL`, `JWT_SECRET`, `OPENAI_API_KEY`; created separately by the operator before deployment — never committed to source.
- **Kubernetes Service (Backend)**: ClusterIP type — accessible only within the cluster via DNS name `todo-backend`.
- **Kubernetes Service (Frontend)**: NodePort type — accessible from the host via `minikube service`.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Both backend and frontend pods reach `Running` with `1/1 READY` within 120 seconds of `helm upgrade --install` on a clean Minikube cluster.
- **SC-002**: The full Phase III Todo Chatbot application is accessible in the browser via `minikube service` — login, task management, and AI chatbot features all work end-to-end.
- **SC-003**: `helm lint` passes with zero errors on both charts before any deployment.
- **SC-004**: Scaling the backend to 2 replicas via a `values.yaml` change and `helm upgrade` produces 2 running pods within 60 seconds.
- **SC-005**: `helm rollback` successfully restores the previous working revision when a bad deployment is detected — pods return to `Running` state within 120 seconds of rollback.
- **SC-006**: No secret values (database credentials, API keys, JWT secrets) appear in any chart file, `values.yaml`, or Kubernetes manifest committed to the repository.
- **SC-007**: The entire deployment (both services) can be reproduced from a clean Minikube cluster using only the checked-in Helm charts and a pre-created Kubernetes Secret.

## Assumptions

- The `todo-backend:latest` and `todo-frontend:latest` Docker images from Spec 007 are already loaded into the Minikube image cache (`minikube image load`).
- Minikube is running and `kubectl` is configured to point to it.
- Helm 3+ is installed (`helm version`).
- A Kubernetes Secret named `todo-secrets` will be created by the operator before deployment with `DATABASE_URL`, `JWT_SECRET`, and `OPENAI_API_KEY`.
- The backend service DNS name within the cluster is `todo-backend` (Kubernetes internal DNS).
- The frontend uses `NEXT_PUBLIC_API_BASE_URL` (not `NEXT_PUBLIC_API_URL`) based on Phase III source code.
- `imagePullPolicy: Never` is used for all deployments (local Minikube images).
- The default namespace is used for all resources.
- Health endpoint for backend: `GET /health` → 200 OK.
- Frontend readiness is determined by the root path `GET /` returning 200 OK.

## Dependencies

- Spec 007 (Docker Containerization): `todo-backend:latest` and `todo-frontend:latest` images must be built and loaded into Minikube.
- Minikube running with sufficient CPU (2+) and memory (4GB+).
- Helm 3+ installed locally.
- `kubectl` configured to target the Minikube cluster.
- Kubernetes Secret `todo-secrets` created by operator before chart deployment.
