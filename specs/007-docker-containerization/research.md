# Research: Docker Containerization (Spec 007)

**Branch**: `007-docker-containerization` | **Date**: 2026-03-04

## Research Questions

The following questions were identified from the spec and resolved via best-practice analysis.

---

## Decision 1: Backend Base Image

**Question**: Which Python base image should be used for the FastAPI backend?

**Decision**: `python:3.11-slim`

**Rationale**: The Phase III backend targets Python 3.11 (see CLAUDE.md Active Technologies).
`slim` variant strips unnecessary OS packages, reducing image size by ~60% vs the full image
while retaining pip and standard library. Alpine has known C-extension compatibility issues
with some Python packages (e.g., psycopg2-binary) that can cause silent build failures.

**Alternatives considered**:
- `python:3.11-alpine` — smaller but breaks psycopg2-binary; requires compile toolchain
- `python:3.11` (full) — 1.5GB+; not acceptable for production
- `python:3.11-bullseye` — larger than slim; no benefit for this workload

---

## Decision 2: Frontend Base Image & Build Strategy

**Question**: Which Node.js image and build strategy should be used for the Next.js frontend?

**Decision**: Multi-stage Dockerfile — `node:20-alpine` for build, `node:20-alpine` for runtime

**Rationale**: Next.js 16+ requires Node 18+. Node 20 LTS is the stable choice. Alpine minimizes
the final image size. Multi-stage builds separate build-time dependencies (devDependencies,
build tools) from the runtime image — the production image contains only the `.next` build
output and `node_modules` needed to run (`next start`).

**Alternatives considered**:
- Single-stage build — retains all devDependencies in the final image; ~3x larger
- `node:20-slim` — Debian-based; larger than Alpine for this workload
- Standalone output mode (`output: 'standalone'`) — optimal size but requires Next.js config
  change; deferred to avoid modifying Phase III source code

---

## Decision 3: Environment Variable Injection Strategy

**Question**: How should secrets (DATABASE_URL, JWT_SECRET, OPENAI_API_KEY) be passed to containers?

**Decision**: Runtime environment variables via `docker run --env` or `--env-file`; in Minikube
via Kubernetes Secrets (Phase IV); never baked into image layers.

**Rationale**: Docker build ARGs would embed secrets in image history (visible via `docker history`),
violating FR-015 and the constitution's security mandate. Runtime injection is the only safe approach.

**Implementation notes**:
- Local testing: `docker run --env-file .env todo-backend`
- Minikube: `kubectl create secret generic todo-secrets --from-literal=...` (Phase IV)
- `.env` file MUST be listed in `.dockerignore` to prevent accidental COPY into image

**Alternatives considered**:
- Docker build ARGs — secret leaks into image history; rejected (security violation)
- Hardcoded values — rejected per FR-015 and constitution mandate
- Docker secrets (swarm) — Kubernetes Secrets used instead for cluster context

---

## Decision 4: Backend Health Endpoint

**Question**: What path and response does the `/health` endpoint return?

**Decision**: `GET /health` → `{"status": "ok"}` with HTTP 200. Already exists in Phase III
FastAPI codebase per spec assumption.

**Rationale**: The spec (FR-014) and constitution both require a health endpoint. FastAPI
conventionally uses `/health` or `/healthz`. The endpoint MUST return non-200 when the
database is unreachable (edge case requirement). Kubernetes liveness probes will use this path.

**Alternatives considered**:
- `/healthz` (Kubernetes convention) — acceptable; `/health` chosen for consistency with Phase III
- `/` (root redirect) — not a true health check; rejected

---

## Decision 5: Dockerfile Placement

**Question**: Where should the Dockerfiles be placed in the monorepo?

**Decision**:
- Backend Dockerfile: `backend/Dockerfile`
- Frontend Dockerfile: `frontend/Dockerfile`
- `.dockerignore` files: `backend/.dockerignore`, `frontend/.dockerignore`

**Rationale**: Build context should be scoped to each service directory to prevent
unnecessary files from inflating the build context. This follows Docker's convention
for monorepo layouts and matches how `docker build` will be invoked.

**Alternatives considered**:
- Root-level Dockerfiles with named files (`Dockerfile.backend`) — less conventional; rejected
- Single multi-service Dockerfile — violates Separation of Concerns principle

---

## Decision 6: Gordon Integration Approach

**Question**: How does Gordon (Docker AI Agent) integrate into the workflow?

**Decision**: Gordon is invoked interactively via Docker Desktop's AI chat interface, providing
the application directory and asking it to generate an optimal Dockerfile. The generated
Dockerfile is then committed to the repository. Gordon's output is treated as the authoritative
Dockerfile source (FR-007, FR-008).

**Rationale**: Gordon operates within Docker Desktop as an AI assistant for containerization.
It analyzes project structure and generates Dockerfiles following best practices. Claude Code
then validates the output against spec requirements before committing.

**Workflow**:
1. Open Docker Desktop → Gordon chat
2. Provide backend directory context → request Dockerfile generation
3. Review output against FR-009 (minimal base), FR-010 (deps installed), FR-015 (no secrets)
4. Commit to `backend/Dockerfile`
5. Repeat for frontend (FR-011: production build step required)

---

## Decision 7: Minikube Image Loading

**Question**: How are locally built images made available to Minikube?

**Decision**: `minikube image load todo-backend:latest && minikube image load todo-frontend:latest`
Combined with `imagePullPolicy: Never` in Helm chart values.

**Rationale**: Minikube runs its own Docker daemon. Images built on the host are not
automatically available inside the cluster. `minikube image load` copies the image into
Minikube's internal registry. `imagePullPolicy: Never` prevents Kubernetes from attempting
to pull from Docker Hub (which would fail for local images).

**Alternatives considered**:
- `eval $(minikube docker-env)` — points host Docker CLI to Minikube's daemon; build happens
  inside Minikube; simpler but requires shell re-configuration; chosen as fallback
- Local registry (e.g., `registry:2`) — more production-like but adds complexity for Phase IV

---

## Summary Table

| Question | Decision | Key Constraint |
|----------|----------|----------------|
| Backend base image | `python:3.11-slim` | psycopg2-binary compatibility |
| Frontend build strategy | Multi-stage `node:20-alpine` | Minimize prod image size |
| Secret injection | Runtime env vars only | FR-015, constitution security |
| Health endpoint | `GET /health` → 200 | FR-014, K8s probe compatibility |
| Dockerfile placement | `backend/` and `frontend/` dirs | Build context isolation |
| Gordon workflow | Docker Desktop AI chat | FR-007/FR-008 mandate |
| Minikube loading | `minikube image load` | `imagePullPolicy: Never` |
