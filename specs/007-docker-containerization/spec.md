# Feature Specification: Docker Containerization

**Feature Branch**: `007-docker-containerization`
**Created**: 2026-03-04
**Status**: Draft
**Input**: User description: "Containerize frontend and backend Phase III Todo Chatbot using Docker Desktop and Gordon AI Agent"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Containerize the Backend Service (Priority: P1)

A DevOps engineer (or AI agent) needs to package the Phase III FastAPI backend into a Docker
image so it can run identically in any environment. The backend image must include all Python
dependencies, expose port 8000, and accept runtime configuration via environment variables
(database URL, JWT secret, OpenAI API key).

**Why this priority**: The backend is the core service. Without a working backend container,
no other service (frontend, cluster) can function. This is the foundation of the entire
containerization effort.

**Independent Test**: Can be fully tested by building the `todo-backend` image and running a
container locally, then calling `GET /health` — confirms the service starts and serves traffic
with environment-injected configuration.

**Acceptance Scenarios**:

1. **Given** the backend source code and a Gordon-generated Dockerfile, **When** `docker build -t todo-backend .` runs from the backend directory, **Then** the image builds successfully with no errors.
2. **Given** a built `todo-backend` image with env vars `DATABASE_URL`, `JWT_SECRET`, and `OPENAI_API_KEY` injected at runtime, **When** the container starts, **Then** it listens on port 8000 and `GET /health` returns 200 OK.
3. **Given** the container is running, **When** `DATABASE_URL` is missing or invalid, **Then** the application fails to start with a clear error message — not a silent hang.

---

### User Story 2 - Containerize the Frontend Service (Priority: P2)

A DevOps engineer (or AI agent) needs to package the Phase III Next.js frontend into a Docker
image. The frontend image must produce an optimized production build, expose port 3000, and
accept the backend API URL as a runtime environment variable so it can connect to the backend
container.

**Why this priority**: The frontend depends on the backend being containerized first. Once
the backend container is available, the frontend container completes the deployable two-tier system.

**Independent Test**: Can be fully tested by building the `todo-frontend` image, running a
container with `NEXT_PUBLIC_API_URL` set, and accessing the app at `http://localhost:3000` —
the login page renders and frontend requests route to the correct backend URL.

**Acceptance Scenarios**:

1. **Given** the frontend source code and a Gordon-generated Dockerfile, **When** `docker build -t todo-frontend .` runs from the frontend directory, **Then** the image builds successfully with a production Next.js build.
2. **Given** a built `todo-frontend` image with `NEXT_PUBLIC_API_URL` injected at runtime, **When** the container starts, **Then** it serves the application on port 3000 and the login page loads correctly.
3. **Given** both `todo-frontend` and `todo-backend` containers are running on the same network, **When** a user logs in via the frontend, **Then** the frontend successfully communicates with the backend and the user reaches the task dashboard.

---

### User Story 3 - Gordon AI-Assisted Dockerfile Generation (Priority: P3)

The Gordon Docker AI Agent assists in generating and validating Dockerfiles so no human writes
them manually. Gordon analyzes the project structure, recommends base images, optimizes layer
caching, and ensures best practices (multi-stage builds, minimal layers, non-root user where
applicable).

**Why this priority**: The constitution mandates AI-assisted operations. Gordon is the
authorized agent for containerization. No manual Dockerfile authoring is permitted.

**Independent Test**: Can be fully tested by invoking Gordon on each service directory and
confirming it produces a valid Dockerfile that builds without errors.

**Acceptance Scenarios**:

1. **Given** the backend source directory, **When** Gordon is invoked to generate a Dockerfile, **Then** it produces a Dockerfile using a minimal Python base image with proper dependency installation, port exposure, and no hardcoded secrets.
2. **Given** the frontend source directory, **When** Gordon is invoked to generate a Dockerfile, **Then** it produces a Dockerfile using a Node.js base image with a production build step and port 3000 exposed.
3. **Given** a Gordon-generated Dockerfile, **When** `docker build` is run, **Then** no errors occur and the resulting image size is minimized (no development dependencies in production layer).

---

### Edge Cases

- What happens when a required environment variable (`DATABASE_URL`, `JWT_SECRET`) is not set at container start? The application MUST fail fast with a descriptive error — not start silently in a broken state.
- What happens when the backend container cannot reach the Neon PostgreSQL database? The health endpoint MUST return a non-200 status and the error MUST be logged.
- What happens if the Docker build fails due to a dependency conflict? The build MUST exit with a non-zero code and print the failing step clearly.
- What happens when the frontend container's `NEXT_PUBLIC_API_URL` points to an unreachable backend? The frontend MUST display a clear connection error to the user, not a blank page.
- What happens when the same image tag (`latest`) is built twice? The old image is replaced; the new image MUST be reloadable into Minikube without cache conflicts.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The system MUST produce a Docker image named `todo-backend:latest` for the Phase III FastAPI backend service.
- **FR-002**: The system MUST produce a Docker image named `todo-frontend:latest` for the Phase III Next.js frontend service.
- **FR-003**: The `todo-backend` image MUST expose port 8000 as its container port.
- **FR-004**: The `todo-frontend` image MUST expose port 3000 as its container port.
- **FR-005**: The `todo-backend` container MUST accept all sensitive configuration (database URL, JWT secret, OpenAI API key) exclusively via environment variables at runtime — no hardcoded values in the image.
- **FR-006**: The `todo-frontend` container MUST accept the backend API base URL via an environment variable at runtime.
- **FR-007**: The `todo-backend` Dockerfile MUST be generated by Gordon (Docker AI Agent) — no manual authoring permitted.
- **FR-008**: The `todo-frontend` Dockerfile MUST be generated by Gordon (Docker AI Agent) — no manual authoring permitted.
- **FR-009**: Both Dockerfiles MUST use official minimal base images to minimize image size and attack surface.
- **FR-010**: The `todo-backend` Dockerfile MUST install all Python dependencies from the project's dependency file during the image build step.
- **FR-011**: The `todo-frontend` Dockerfile MUST execute a production build of the Next.js application during the image build step.
- **FR-012**: Both images MUST build successfully via `docker build` without errors.
- **FR-013**: Both built images MUST be loadable into the Minikube local image cache for Phase IV cluster deployment.
- **FR-014**: The `todo-backend` container MUST expose a `/health` endpoint that returns 200 OK when the service is running and connected.
- **FR-015**: Neither image MUST contain any hardcoded secret values in any image layer.

### Key Entities

- **Backend Docker Image** (`todo-backend:latest`): Contains the FastAPI application, all Python dependencies, and the AI chatbot agent layer; configuration injected at runtime; exposes port 8000.
- **Frontend Docker Image** (`todo-frontend:latest`): Contains the production-built Next.js application; configuration injected at runtime; exposes port 3000.
- **Dockerfile (Backend)**: Gordon-generated build instructions for the backend image; placed in the backend service directory.
- **Dockerfile (Frontend)**: Gordon-generated build instructions for the frontend image; placed in the frontend service directory.
- **Runtime Environment Variables**: Configuration values injected at container start — never baked into the image; includes database connection string, JWT secret, API keys, and service URLs.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Both `todo-backend` and `todo-frontend` Docker images build from scratch in a single command with zero errors.
- **SC-002**: The `todo-backend` container starts and responds to a health check within 30 seconds of launch when valid environment variables are provided.
- **SC-003**: The `todo-frontend` container starts and serves the application within 60 seconds of launch.
- **SC-004**: A user can complete a full login and task management flow through the frontend when both containers run together with correct environment variables injected at runtime.
- **SC-005**: Both Docker images are successfully loaded into the Minikube image cache and confirmed available for cluster deployment with no image pull errors.
- **SC-006**: Inspection of both image layers confirms zero embedded secret values.
- **SC-007**: Gordon generates both Dockerfiles without human-authored overrides — all Dockerfile content is AI-generated.

## Assumptions

- The Phase III backend source code (FastAPI + OpenAI Agents SDK + SQLModel) is present and functional.
- The Phase III frontend source code (Next.js 16+ App Router + ChatKit) is present and functional.
- Docker Desktop is installed and running on the local machine.
- Gordon (Docker AI Agent) is available via Docker Desktop.
- Minikube is installed for SC-005 validation.
- The Neon PostgreSQL database remains external (cloud-hosted) — it is not containerized.
- The backend uses a `requirements.txt` or equivalent file listing Python dependencies.
- The frontend uses `npm` as the package manager.
- Image tags default to `latest` for initial Phase IV development iteration.

## Dependencies

- Phase III backend (specs 004–006): FastAPI service must be complete and working before containerization.
- Phase III frontend (spec 003): Next.js application must be complete and working before containerization.
- Docker Desktop installed and the Docker daemon running.
- Gordon AI Agent accessible via Docker Desktop.
- Minikube running for Minikube cache validation (SC-005).
- Neon PostgreSQL instance accessible for integration health check.
