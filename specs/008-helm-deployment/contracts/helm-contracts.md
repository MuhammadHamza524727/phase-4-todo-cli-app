# Helm Deployment Contracts (Spec 008)

**Branch**: `008-helm-deployment` | **Date**: 2026-03-04

---

## Contract 1: Backend Chart Lint

**Command**: `helm lint ./charts/todo-backend`

**Success contract**:
- Exit code: `0`
- Output: `1 chart(s) linted, 0 chart(s) failed`

**Failure contract**:
- Any `[ERROR]` in output → fix the template before proceeding
- `[WARNING]` on missing optional fields → acceptable but should be addressed

---

## Contract 2: Frontend Chart Lint

**Command**: `helm lint ./charts/todo-frontend`

**Success contract**:
- Exit code: `0`
- Output: `1 chart(s) linted, 0 chart(s) failed`

---

## Contract 3: Backend Helm Deploy

**Pre-condition**: `todo-secrets` Kubernetes Secret exists, `todo-backend:latest` loaded in Minikube.

**Command**:
```bash
helm upgrade --install todo-backend ./charts/todo-backend \
  --values ./charts/todo-backend/values.yaml \
  --wait --timeout 120s
```

**Success contract**:
- Exit code: `0`
- Output: `STATUS: deployed`
- `kubectl get pods -l app.kubernetes.io/name=todo-backend` → `Running` with `1/1 READY`
- `kubectl logs <backend-pod>` → no ERROR lines on startup

**Failure contract**:
- Exit code: non-zero (with `--wait` flag, deployment failure triggers non-zero exit)
- `kubectl describe pod <pod-name>` → identifies root cause (ImagePullBackOff, CrashLoopBackOff, etc.)
- `--atomic` flag auto-rollback restores previous revision

---

## Contract 4: Frontend Helm Deploy

**Pre-condition**: Backend is deployed and healthy, `todo-frontend:latest` loaded in Minikube,
frontend image built with correct `NEXT_PUBLIC_API_BASE_URL`.

**Command**:
```bash
helm upgrade --install todo-frontend ./charts/todo-frontend \
  --values ./charts/todo-frontend/values.yaml \
  --wait --timeout 120s
```

**Success contract**:
- Exit code: `0`
- `kubectl get pods -l app.kubernetes.io/name=todo-frontend` → `Running` with `1/1 READY`
- `minikube service todo-frontend --url` → returns accessible URL

---

## Contract 5: Application End-to-End

**Pre-condition**: Both pods Running 1/1.

**Command**: Open URL from `minikube service todo-frontend --url` in browser.

**Success contract**:

| Action | Expected Result |
|--------|----------------|
| Open frontend URL | Login page renders |
| Sign in with valid credentials | Redirected to task dashboard |
| Create a task | Task appears in list |
| Chat with AI | AI responds and creates/lists tasks |
| Refresh page | Session persists (JWT) |

---

## Contract 6: Helm Rollback

**Trigger**: Bad deployment detected (pod CrashLoopBackOff or failed readiness probe).

**Command**: `helm rollback todo-backend 0` (roll back to last successful revision)

**Success contract**:
- `helm history todo-backend` shows new revision with `SUPERSEDED` status on the bad one
- Pod returns to `Running 1/1` within 120 seconds
- Application functional after rollback

---

## Contract 7: Scale to 2 Replicas

**Command**: Update `values.yaml` `replicaCount: 2`, then:
```bash
helm upgrade todo-backend ./charts/todo-backend --values ./charts/todo-backend/values.yaml
```

**Success contract**:
- `kubectl get pods -l app.kubernetes.io/name=todo-backend` → 2 pods both `Running 1/1`
- Scale-up completes within 60 seconds
- Requests load-balanced across both pods

---

## Contract 8: Secret Reference Validation

**Pre-condition**: `todo-secrets` does NOT exist.

**When**: `helm upgrade --install todo-backend` is run.

**Expected**:
- Pod enters `Pending` or `CrashLoopBackOff`
- `kubectl describe pod <name>` references missing secret
- No application traffic is served in the broken state

---

## Contract 9: Dry Run Validation

**Command**: `helm upgrade --install todo-backend ./charts/todo-backend --dry-run`

**Success contract**:
- Exit code: `0`
- Rendered YAML output shows correct image, port, secretRef, probes
- No `nil pointer` or template errors in output
