---

description: "Task list for Docker Containerization (Spec 007)"

---

# Tasks: Docker Containerization

**Input**: Design documents from `/specs/007-docker-containerization/`
**Prerequisites**: plan.md ✅, spec.md ✅, research.md ✅, data-model.md ✅, contracts/ ✅, quickstart.md ✅

**Tests**: Manual smoke tests only (no automated tests — not requested in spec).

**Organization**: Tasks grouped by user story for independent implementation and testing.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2, US3)

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Verify Phase III source readiness and create Docker build context files.

- [x] T001 Verify Phase III backend source is complete and accessible at `backend/` — confirm `main.py` and `requirements.txt` exist
- [x] T002 [P] Verify Phase III frontend source is complete and accessible at `frontend/` — confirm `package.json` and Next.js config exist
- [x] T003 Create `backend/.dockerignore` excluding `.env`, `__pycache__/`, `*.pyc`, `.git/`, `.specify/`, `specs/`, `tests/`, `*.md` (see data-model.md)
- [x] T004 [P] Create `frontend/.dockerignore` excluding `.env`, `.env.*`, `.env.local`, `node_modules/`, `.next/`, `.git/`, `.specify/`, `specs/`, `*.md` (see data-model.md)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Verify tooling is available before any containerization work begins.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [ ] T005 Verify Docker Desktop is running: run `docker info` and confirm no errors
- [ ] T006 [P] Verify Gordon AI Agent is accessible in Docker Desktop (open Docker Desktop → confirm Gordon chat panel loads)
- [ ] T007 [P] Verify Minikube is running: run `minikube status` and confirm `host: Running`, `kubelet: Running`, `apiserver: Running`

**Checkpoint**: Docker Desktop, Gordon, and Minikube confirmed running — user story work can now begin.

---

## Phase 3: User Story 1 — Containerize the Backend Service (Priority: P1) 🎯 MVP

**Goal**: Produce a working `todo-backend:latest` Docker image that runs the Phase III FastAPI
service with environment-variable-only configuration and passes a health check.

**Independent Test**: `docker run --rm -p 8000:8000 --env-file backend/.env todo-backend:latest`
then `curl http://localhost:8000/health` returns `200 OK`. No manual code edits to source.

### Implementation for User Story 1

- [x] T008 [US1] Invoke Gordon via Docker Desktop AI chat — provide backend context and request Dockerfile generation; prompt: "Generate a production Dockerfile for a Python 3.11 FastAPI app using python:3.11-slim. Install deps from requirements.txt. No hardcoded env vars. Expose port 8000. Entrypoint: uvicorn main:app --host 0.0.0.0 --port 8000." Save output as `backend/Dockerfile`
- [x] T009 [US1] Review Gordon-generated `backend/Dockerfile` against contracts: confirm `FROM python:3.11-slim`, `COPY requirements.txt`, `RUN pip install`, `EXPOSE 8000`, no `ENV` with secret values (FR-009, FR-010, FR-015)
- [ ] T010 [US1] Build backend image: run `docker build -t todo-backend:latest ./backend` — confirm exit code 0 and image appears in `docker images`
- [ ] T011 [US1] Create `backend/.env` (do not commit) with `DATABASE_URL`, `JWT_SECRET`, `OPENAI_API_KEY` values for local testing
- [ ] T012 [US1] Run backend container locally: `docker run --rm -p 8000:8000 --env-file backend/.env todo-backend:latest` — confirm container stays running
- [ ] T013 [US1] Validate health endpoint: `curl http://localhost:8000/health` — confirm `200 OK` and JSON body (SC-002)
- [ ] T014 [US1] Validate fail-fast behavior: run container without `DATABASE_URL` env var — confirm container exits with non-zero code and descriptive error within 5 seconds (edge case contract)
- [ ] T015 [US1] Validate secret hygiene: `docker history --no-trunc todo-backend:latest` — confirm no layer contains `DATABASE_URL=`, `JWT_SECRET=`, or `OPENAI_API_KEY=` (SC-006, FR-015)

**Checkpoint**: `todo-backend:latest` builds, starts, and returns 200 OK on `/health` — User Story 1 complete.

---

## Phase 4: User Story 2 — Containerize the Frontend Service (Priority: P2)

**Goal**: Produce a working `todo-frontend:latest` Docker image that serves the Phase III Next.js
application on port 3000, accepts `NEXT_PUBLIC_API_URL` at runtime, and communicates with the
backend container successfully.

**Independent Test**: `docker run --rm -p 3000:3000 -e NEXT_PUBLIC_API_URL=http://localhost:8000 todo-frontend:latest`
then open `http://localhost:3000` — login page loads. Full stack test: login flow completes.

### Implementation for User Story 2

- [x] T016 [US2] Invoke Gordon via Docker Desktop AI chat — provide frontend context and request Dockerfile generation; prompt: "Generate a production multi-stage Dockerfile for a Next.js 16 app. Stage 1: node:20-alpine, npm ci, npm run build. Stage 2: node:20-alpine, copy .next/, public/, package.json, production node_modules. No hardcoded env vars. Expose port 3000. CMD: npm start." Save output as `frontend/Dockerfile`
- [x] T017 [US2] Review Gordon-generated `frontend/Dockerfile` against contracts: confirm multi-stage pattern, `FROM node:20-alpine`, `npm ci`, `npm run build` (next build), `EXPOSE 3000`, no hardcoded env vars (FR-008, FR-009, FR-011)
- [ ] T018 [US2] Build frontend image: run `docker build -t todo-frontend:latest ./frontend` — confirm exit code 0 and build log shows Next.js production build completion
- [ ] T019 [US2] Run frontend container locally: `docker run --rm -p 3000:3000 -e NEXT_PUBLIC_API_URL=http://localhost:8000 todo-frontend:latest` — confirm container starts within 60 seconds (SC-003)
- [ ] T020 [US2] Validate frontend serves at `http://localhost:3000` — confirm login page HTML loads with status 200
- [ ] T021 [US2] Run full stack integration test: create Docker network `docker network create todo-network`, start backend on network, start frontend pointing to backend container DNS name, verify login flow completes end-to-end (SC-004)
- [ ] T022 [US2] Validate secret hygiene: `docker history --no-trunc todo-frontend:latest` — confirm no layer contains secrets or `.env` file contents (SC-006)
- [ ] T023 [US2] Tear down full stack test: `docker stop todo-backend todo-frontend && docker network rm todo-network`

**Checkpoint**: `todo-frontend:latest` builds, serves login page, and completes login flow with backend — User Story 2 complete.

---

## Phase 5: User Story 3 — Minikube Image Loading & Gordon Validation (Priority: P3)

**Goal**: Load both images into the Minikube local image cache, confirm they are available for
Phase IV Helm deployment, and verify Gordon generated both Dockerfiles without human overrides.

**Independent Test**: `minikube image ls | grep todo` returns both `todo-backend:latest` and
`todo-frontend:latest`. A test Kubernetes pod with `imagePullPolicy: Never` starts without
`ImagePullBackOff`.

### Implementation for User Story 3

- [ ] T024 [US3] Load backend image into Minikube: run `minikube image load todo-backend:latest` — confirm exit code 0
- [ ] T025 [US3] Load frontend image into Minikube: run `minikube image load todo-frontend:latest` — confirm exit code 0
- [ ] T026 [US3] Validate both images in Minikube cache: run `minikube image ls | grep todo` — confirm both `todo-backend:latest` and `todo-frontend:latest` appear (SC-005)
- [ ] T027 [US3] Validate Gordon authorship: review git diff of `backend/Dockerfile` and `frontend/Dockerfile` — confirm no human-authored lines exist (all content generated by Gordon per FR-007, FR-008, SC-007)

**Checkpoint**: Both images in Minikube cache and confirmed Gordon-generated — User Story 3 complete.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Image versioning, final validation, and repository hygiene.

- [ ] T028 [P] Tag backend image with semantic version: `docker tag todo-backend:latest todo-backend:0.1.0`
- [ ] T029 [P] Tag frontend image with semantic version: `docker tag todo-frontend:latest todo-frontend:0.1.0`
- [x] T030 Verify `backend/.env` and `frontend/.env` (local secret files) are listed in `.gitignore` — confirm they will not be committed
- [ ] T031 Run quickstart.md validation checklist — check all checkboxes and confirm every step passes
- [ ] T032 Commit Dockerfiles and .dockerignore files: `git add backend/Dockerfile backend/.dockerignore frontend/Dockerfile frontend/.dockerignore && git commit -m "feat: add Gordon-generated Dockerfiles for backend and frontend"`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — start immediately; T003 and T004 can run in parallel
- **Foundational (Phase 2)**: Depends on Phase 1 completion — BLOCKS all user stories; T005, T006, T007 can run in parallel
- **User Story 1 (Phase 3)**: Depends on Phase 2 — T008 through T015 run sequentially
- **User Story 2 (Phase 4)**: Depends on Phase 3 completion (backend image must exist for full stack test)
- **User Story 3 (Phase 5)**: Depends on Phase 4 completion (both images must be built)
- **Polish (Phase 6)**: Depends on all user stories; T028 and T029 can run in parallel

### User Story Dependencies

- **US1 (P1)**: Depends only on Foundational phase
- **US2 (P2)**: Depends on US1 completion (backend image required for T021 full stack test)
- **US3 (P3)**: Depends on US2 completion (both images must be built before Minikube load)

### Within Each User Story

- Gordon invocation → Review → Build → Test → Validate (sequential)
- Health check validation (T013) must follow container start (T012)
- Full stack test (T021) must follow both backend and frontend container validation

---

## Parallel Opportunities

```bash
# Phase 1 — run together:
Task: "Create backend/.dockerignore"
Task: "Create frontend/.dockerignore"
Task: "Verify backend source at backend/"
Task: "Verify frontend source at frontend/"

# Phase 2 — run together:
Task: "Verify Docker Desktop is running"
Task: "Verify Gordon is accessible"
Task: "Verify Minikube is running"

# Phase 6 — run together:
Task: "Tag todo-backend:0.1.0"
Task: "Tag todo-frontend:0.1.0"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL — blocks all stories)
3. Complete Phase 3: User Story 1 (backend container only)
4. **STOP and VALIDATE**: `curl http://localhost:8000/health` returns 200 OK
5. Demo backend-only containerization if needed

### Incremental Delivery

1. Setup + Foundational → tooling confirmed
2. User Story 1 → `todo-backend:latest` built and passing health check (MVP)
3. User Story 2 → `todo-frontend:latest` built, login flow works end-to-end
4. User Story 3 → both images in Minikube cache, ready for Phase IV Helm deployment
5. Polish → images tagged, Dockerfiles committed, validation complete

---

## Notes

- [P] tasks operate on different files with no shared dependencies — safe to parallelize
- [Story] labels map each task to its user story for traceability to spec.md
- Gordon MUST generate Dockerfiles — do not manually author or edit them (FR-007, FR-008)
- `backend/.env` MUST never be committed (validate with T030)
- Each checkpoint produces a demonstrable, independently valuable increment
- If Gordon produces an incomplete Dockerfile, re-prompt Gordon — do not manually fix
- Commit only `Dockerfile` and `.dockerignore` files, never `.env` or secret files
