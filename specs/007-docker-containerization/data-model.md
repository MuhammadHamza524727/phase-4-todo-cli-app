# Data Model: Docker Containerization (Spec 007)

**Branch**: `007-docker-containerization` | **Date**: 2026-03-04

> Note: This feature produces build artifacts (Docker images, Dockerfiles) rather than
> database schema changes. The data model here documents the configuration contracts and
> artifact structures.

## Artifact Model

### Backend Docker Image (`todo-backend:latest`)

```
todo-backend:latest
├── Base Layer        : python:3.11-slim
├── Dependency Layer  : pip install -r requirements.txt
├── Application Layer : COPY backend source code
├── Exposed Port      : 8000
├── Entrypoint        : uvicorn main:app --host 0.0.0.0 --port 8000
└── Runtime Env Vars  :
    ├── DATABASE_URL      (required) — Neon PostgreSQL connection string
    ├── JWT_SECRET        (required) — JWT signing secret
    ├── OPENAI_API_KEY    (required) — OpenAI API key for Agents SDK
    └── PORT              (optional, default: 8000)
```

### Frontend Docker Image (`todo-frontend:latest`)

```
todo-frontend:latest
├── Stage 1 — Builder :
│   ├── Base          : node:20-alpine
│   ├── COPY          : package.json, package-lock.json
│   ├── RUN           : npm ci
│   ├── COPY          : remaining source
│   └── RUN           : npm run build (next build)
├── Stage 2 — Runtime :
│   ├── Base          : node:20-alpine
│   ├── COPY --from=builder : .next/, public/, package.json, node_modules
│   ├── Exposed Port  : 3000
│   └── Entrypoint    : npm start (next start)
└── Runtime Env Vars  :
    └── NEXT_PUBLIC_API_URL  (required) — Backend service URL
```

## Environment Variable Contract

### Backend Container

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `DATABASE_URL` | Yes | — | Neon PostgreSQL connection string (postgresql://...) |
| `JWT_SECRET` | Yes | — | Secret key for JWT signing and verification |
| `OPENAI_API_KEY` | Yes | — | API key for OpenAI Agents SDK |
| `PORT` | No | `8000` | Port the server listens on |
| `HOST` | No | `0.0.0.0` | Bind address |

**Validation rule**: If `DATABASE_URL` or `JWT_SECRET` is absent at startup, the process MUST
exit with a non-zero code and a descriptive error message.

### Frontend Container

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `NEXT_PUBLIC_API_URL` | Yes | — | Base URL of the backend service (e.g., http://todo-backend:8000) |

**Note**: `NEXT_PUBLIC_*` variables are baked into the Next.js build at build time. For
Minikube deployment, the value will be the Kubernetes service DNS name or the NodePort URL.
For local Docker testing, this is `http://localhost:8000`.

## File Artifact Locations

| Artifact | Path in Repo | Generator |
|----------|-------------|-----------|
| Backend Dockerfile | `backend/Dockerfile` | Gordon AI Agent |
| Frontend Dockerfile | `frontend/Dockerfile` | Gordon AI Agent |
| Backend .dockerignore | `backend/.dockerignore` | Claude Code |
| Frontend .dockerignore | `frontend/.dockerignore` | Claude Code |

## .dockerignore Content (Both Services)

These files prevent secrets and unnecessary files from entering the build context:

**Backend** (`backend/.dockerignore`):
```
.env
.env.*
__pycache__/
*.pyc
*.pyo
.git/
.gitignore
*.md
.specify/
specs/
tests/
```

**Frontend** (`frontend/.dockerignore`):
```
.env
.env.*
.env.local
node_modules/
.next/
.git/
.gitignore
*.md
.specify/
specs/
```

## Image Build Commands

```bash
# Backend
docker build -t todo-backend:latest ./backend

# Frontend
docker build -t todo-frontend:latest ./frontend

# Load into Minikube
minikube image load todo-backend:latest
minikube image load todo-frontend:latest
```

## Local Test Commands

```bash
# Backend (with env file)
docker run --rm -p 8000:8000 \
  --env-file ./backend/.env \
  todo-backend:latest

# Frontend (pointing to local backend)
docker run --rm -p 3000:3000 \
  -e NEXT_PUBLIC_API_URL=http://localhost:8000 \
  todo-frontend:latest

# Health check
curl http://localhost:8000/health
```

## State Transitions

```
Source Code
    │
    ▼ Gordon generates Dockerfile
Dockerfile (committed)
    │
    ▼ docker build
Docker Image (local)
    │
    ▼ docker run (local test)
Running Container (local validation)
    │
    ▼ minikube image load
Image in Minikube Cache (ready for Phase IV Helm deploy)
```
