# Research: Helm Deployment on Minikube (Spec 008)

**Branch**: `008-helm-deployment` | **Date**: 2026-03-04

---

## Decision 1: Helm Chart Structure (Standard vs Minimal)

**Question**: Should charts use the full `helm create` scaffold or a minimal hand-crafted structure?

**Decision**: Minimal but complete structure — `Chart.yaml`, `values.yaml`, `templates/deployment.yaml`,
`templates/service.yaml`, `templates/configmap.yaml` (if needed), `templates/_helpers.tpl`.

**Rationale**: `helm create` generates boilerplate (ingress, serviceAccount, autoscaling, tests)
not needed for Phase IV. A minimal chart is easier to understand, faster to lint, and meets all
spec requirements without unnecessary complexity (constitution: smallest viable change).

**Alternatives considered**:
- `helm create` scaffold — generates ~10 files; most unused; rejected (over-engineering)
- Single chart with subcharts — adds complexity; rejected (separation of concerns principle)

---

## Decision 2: Kubernetes Secret Creation Strategy

**Question**: How is `todo-secrets` created before chart deployment?

**Decision**: Manual `kubectl create secret` command run once by the operator before any `helm upgrade`.
The secret name is referenced in chart templates via `envFrom.secretRef.name` or `env.valueFrom.secretKeyRef`.

**Rationale**: Helm should NOT manage secrets containing real credentials — committing secrets
to Helm chart values would be a security violation (FR-009, constitution). The operator creates
the secret manually with actual values from the `.env` file. The chart only references the secret
by name.

**Command**:
```bash
kubectl create secret generic todo-secrets \
  --from-literal=DATABASE_URL="<value>" \
  --from-literal=JWT_SECRET="<value>" \
  --from-literal=OPENAI_API_KEY="<value>"
```

**Alternatives considered**:
- Helm Secrets plugin (SOPS encryption) — adds tooling dependency; out of scope for Phase IV
- External Secrets Operator — requires additional cluster setup; overkill for local dev
- Values file with secrets — rejected (security violation per FR-009 and constitution)

---

## Decision 3: Frontend Backend URL Configuration

**Question**: How does the frontend container know the backend service URL inside the cluster?

**Decision**: The frontend Helm chart's `values.yaml` sets `backendApiUrl: "http://todo-backend:8000"`
(Kubernetes internal DNS). This value is passed as a Docker build-arg when building the image,
OR as a runtime env var if the frontend supports server-side env injection.

**Important constraint** (confirmed from `.env` and Phase III source):
- The frontend uses `NEXT_PUBLIC_API_BASE_URL` (not `NEXT_PUBLIC_API_URL`)
- `NEXT_PUBLIC_*` vars in Next.js are baked at **build time** — they cannot be changed at runtime
- For the Minikube deployment, the image must be rebuilt with `--build-arg NEXT_PUBLIC_API_BASE_URL=http://todo-backend:8000`
- The Helm chart records this as a note in values.yaml

**Alternatives considered**:
- Server-side proxy (Next.js rewrites) — would allow runtime injection; not configured in Phase III
- ConfigMap with env var — works for non-public (server-side) vars only

---

## Decision 4: Service Types

**Question**: What Kubernetes Service types to use for frontend and backend?

**Decision**:
- **Backend**: `ClusterIP` — internal cluster access only; frontend reaches it via `http://todo-backend:8000`
- **Frontend**: `NodePort` — exposes on a high port (30000–32767) on the Minikube node IP; accessible via `minikube service todo-frontend --url`

**Rationale**: ClusterIP is the default and most secure for backend (no external exposure).
NodePort is the simplest way to expose a service on Minikube without LoadBalancer (which
requires cloud provider support or `minikube tunnel`).

**Alternatives considered**:
- LoadBalancer (frontend) — requires `minikube tunnel`; adds operational complexity; rejected
- NodePort for both — rejected; backend should not be directly accessible from host
- Ingress — adds ingress controller dependency; out of scope for Phase IV

---

## Decision 5: Health Probe Paths and Timing

**Question**: What paths and timing parameters to use for liveness and readiness probes?

**Decision**:

**Backend probes**:
- Liveness: `GET /health`, initialDelaySeconds: 20, periodSeconds: 30, failureThreshold: 3
- Readiness: `GET /health`, initialDelaySeconds: 15, periodSeconds: 10, failureThreshold: 3

**Frontend probes**:
- Liveness: `GET /`, initialDelaySeconds: 30, periodSeconds: 30, failureThreshold: 3
- Readiness: `GET /`, initialDelaySeconds: 20, periodSeconds: 10, failureThreshold: 3

**Rationale**: Backend starts faster (Python/uvicorn, ~10-15s). Frontend build output starts
in ~20-30s (Node.js cold start). `initialDelaySeconds` prevents premature probe failures during
startup. All probe paths confirmed from Phase III source (`/health` in main.py, `/` for frontend).

---

## Decision 6: Resource Requests and Limits

**Question**: What CPU/memory values to set for Minikube (limited resources)?

**Decision**:

| Service | CPU Request | CPU Limit | Memory Request | Memory Limit |
|---------|-------------|-----------|----------------|--------------|
| Backend | 100m | 500m | 256Mi | 512Mi |
| Frontend | 100m | 500m | 256Mi | 512Mi |

**Rationale**: Minikube default runs on 2 CPUs and 4GB RAM. These limits leave headroom for
the Kubernetes control plane and 2 replicas if scaled. Values are configurable via `values.yaml`.

---

## Decision 7: imagePullPolicy

**Decision**: `imagePullPolicy: Never` for both deployments.

**Rationale**: Images are loaded into Minikube's internal image registry via `minikube image load`.
Setting `imagePullPolicy: Never` prevents Kubernetes from attempting a Docker Hub pull (which
would fail for local images named `todo-backend:latest` and `todo-frontend:latest`). This is
mandated by FR-011 and the constitution's Kubernetes deployment stack section.

---

## Decision 8: Helm Installation (Tooling)

**Current state**: Helm is NOT installed on this machine (confirmed via `helm --version` failure).

**Resolution**: Helm must be installed before executing the implementation tasks.

**Install method** (Windows, Chocolatey):
```powershell
choco install kubernetes-helm
```

**Or winget**:
```powershell
winget install Helm.Helm
```

**Or Minikube + Helm together**:
```powershell
choco install minikube kubernetes-helm
```

Minikube is also not installed — both must be installed before T001 in tasks.md.

---

## Summary Table

| Question | Decision |
|----------|----------|
| Chart structure | Minimal: Chart.yaml + values.yaml + 2 templates + _helpers.tpl |
| Secret management | kubectl create secret (operator); chart references by name |
| Frontend backend URL | NEXT_PUBLIC_API_BASE_URL baked at build time via --build-arg |
| Service types | Backend: ClusterIP; Frontend: NodePort |
| Probe paths | Backend: /health; Frontend: / |
| Resource limits | 100m-500m CPU, 256Mi-512Mi memory per service |
| imagePullPolicy | Never (local Minikube images from Spec 007) |
| Helm/Minikube | Must be installed before implementation begins |
