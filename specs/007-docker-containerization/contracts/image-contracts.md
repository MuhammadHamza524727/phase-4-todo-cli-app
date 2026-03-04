# Image & Container Contracts: Docker Containerization (Spec 007)

**Branch**: `007-docker-containerization` | **Date**: 2026-03-04

## Contract 1: Backend Image Build

**Input**: `backend/` directory with `Dockerfile` and `requirements.txt`

**Command**: `docker build -t todo-backend:latest ./backend`

**Success contract**:
- Exit code: `0`
- Image `todo-backend:latest` appears in `docker images`
- No secrets, tokens, or credentials visible in `docker history todo-backend:latest`

**Failure contract**:
- Exit code: non-zero
- Build log contains the failing step and reason
- No partial image left dangling (or cleanup with `docker image prune`)

---

## Contract 2: Backend Container Runtime

**Command**: `docker run --rm -p 8000:8000 --env-file .env todo-backend:latest`

**Required env vars**: `DATABASE_URL`, `JWT_SECRET`, `OPENAI_API_KEY`

**Success contract**:

| Check | Expected |
|-------|----------|
| `GET http://localhost:8000/health` | `200 OK`, body `{"status": "ok"}` |
| `GET http://localhost:8000/docs` | `200 OK` (FastAPI Swagger UI) |
| Container stays running | No `CrashLoopBackOff` / exit within 30 seconds |

**Failure contract** (missing env var):
- Container exits within 5 seconds
- Stderr contains: `DATABASE_URL not set` (or equivalent)
- Exit code: non-zero

---

## Contract 3: Frontend Image Build

**Input**: `frontend/` directory with `Dockerfile`

**Command**: `docker build -t todo-frontend:latest ./frontend`

**Success contract**:
- Exit code: `0`
- Image `todo-frontend:latest` appears in `docker images`
- Build log contains `next build` completion output
- No `.env`, `.env.local`, or `node_modules` from build context copied into final layer

**Failure contract**:
- Exit code: non-zero
- Build log indicates which step failed (npm ci, next build, etc.)

---

## Contract 4: Frontend Container Runtime

**Command**: `docker run --rm -p 3000:3000 -e NEXT_PUBLIC_API_URL=http://localhost:8000 todo-frontend:latest`

**Success contract**:

| Check | Expected |
|-------|----------|
| `GET http://localhost:3000` | `200 OK`, returns HTML with login page |
| Frontend requests backend | Routes to `NEXT_PUBLIC_API_URL` value |
| Container stays running | No exit within 60 seconds |

**Failure contract** (invalid NEXT_PUBLIC_API_URL):
- Application renders; login attempt shows user-facing error message
- No blank page or unhandled exception rendered to user

---

## Contract 5: Minikube Image Load

**Commands**:
```bash
minikube image load todo-backend:latest
minikube image load todo-frontend:latest
```

**Success contract**:
- Both commands exit with code `0`
- `minikube image ls | grep todo` shows both images
- Kubernetes pod using `imagePullPolicy: Never` starts without `ImagePullBackOff`

**Failure contract**:
- Load command exits non-zero
- Error message identifies the failing image
- No partial state left in Minikube cache

---

## Contract 6: Gordon Dockerfile Generation

**Trigger**: Human operator invokes Gordon in Docker Desktop with backend/frontend directory context

**Success contract**:
- Gordon produces a complete Dockerfile with no placeholder lines
- Dockerfile uses minimal official base image (python:3.11-slim or node:20-alpine)
- No `ENV` instructions contain secret values
- Frontend Dockerfile contains a multi-stage build pattern
- Backend Dockerfile installs dependencies from requirements.txt
- Both Dockerfiles include `EXPOSE` directive on correct port

**Failure contract**:
- Gordon produces an incomplete or invalid Dockerfile
- Human operator reviews, identifies issue, re-prompts Gordon
- Human MUST NOT manually edit the Dockerfile — re-prompt Gordon instead

---

## Contract 7: Secret Hygiene Validation

**Command**: `docker history --no-trunc todo-backend:latest`

**Success contract**:
- No layer in history contains `DATABASE_URL=`, `JWT_SECRET=`, or `OPENAI_API_KEY=`
- No `.env` file content visible in any layer

**Command**: `docker history --no-trunc todo-frontend:latest`

**Success contract**:
- No layer in history contains any secret values
- `.env.local` not present in image filesystem
