# Data Model: Helm Deployment on Minikube (Spec 008)

**Branch**: `008-helm-deployment` | **Date**: 2026-03-04

> This feature produces Helm chart artifacts (Kubernetes manifests) rather than database schema.
> The data model documents chart structure, template contracts, and values schemas.

---

## Helm Chart Directory Layout

```
charts/
├── todo-backend/
│   ├── Chart.yaml                    # Chart metadata
│   ├── values.yaml                   # Default configurable values
│   └── templates/
│       ├── _helpers.tpl              # Named template helpers
│       ├── deployment.yaml           # Kubernetes Deployment
│       └── service.yaml              # Kubernetes ClusterIP Service
│
└── todo-frontend/
    ├── Chart.yaml                    # Chart metadata
    ├── values.yaml                   # Default configurable values
    └── templates/
        ├── _helpers.tpl              # Named template helpers
        ├── deployment.yaml           # Kubernetes Deployment
        └── service.yaml              # Kubernetes NodePort Service
```

---

## Chart.yaml Schema

**Both charts** share this structure (values differ):

```yaml
# charts/todo-backend/Chart.yaml
apiVersion: v2
name: todo-backend
description: FastAPI backend for the Phase III Todo AI Chatbot
type: application
version: 0.1.0          # Chart version (semver)
appVersion: "0.1.0"     # Application version (matches Docker image tag)
```

```yaml
# charts/todo-frontend/Chart.yaml
apiVersion: v2
name: todo-frontend
description: Next.js frontend for the Phase III Todo AI Chatbot
type: application
version: 0.1.0
appVersion: "0.1.0"
```

---

## values.yaml Schema — Backend

```yaml
# charts/todo-backend/values.yaml

# Docker image configuration
image:
  repository: todo-backend   # Image name (loaded into Minikube)
  tag: latest                # Image tag (use semver for production)
  pullPolicy: Never          # Never pull from registry — use local Minikube cache

# Number of pod replicas
replicaCount: 1

# Container port (must match EXPOSE in Dockerfile)
service:
  type: ClusterIP
  port: 8000                 # Service port (cluster-internal)
  targetPort: 8000           # Container port

# Kubernetes Secret name holding DATABASE_URL, JWT_SECRET, OPENAI_API_KEY
# Created by operator before deployment: kubectl create secret generic todo-secrets ...
secretName: todo-secrets

# CPU and memory resource requests/limits
resources:
  requests:
    cpu: 100m
    memory: 256Mi
  limits:
    cpu: 500m
    memory: 512Mi

# Liveness probe — checks if the container is alive
livenessProbe:
  path: /health
  initialDelaySeconds: 20
  periodSeconds: 30
  failureThreshold: 3

# Readiness probe — checks if the container is ready to serve traffic
readinessProbe:
  path: /health
  initialDelaySeconds: 15
  periodSeconds: 10
  failureThreshold: 3
```

---

## values.yaml Schema — Frontend

```yaml
# charts/todo-frontend/values.yaml

# Docker image configuration
image:
  repository: todo-frontend
  tag: latest
  pullPolicy: Never

# Number of pod replicas
replicaCount: 1

# Service configuration
service:
  type: NodePort
  port: 3000
  targetPort: 3000
  nodePort: 30080            # Optional: pin NodePort (range 30000-32767); leave 0 for auto

# Backend service URL used by the frontend application
# IMPORTANT: NEXT_PUBLIC_API_BASE_URL is baked at build time in Next.js.
# Rebuild the frontend image with:
#   docker build --build-arg NEXT_PUBLIC_API_BASE_URL=http://todo-backend:8000 -t todo-frontend:latest ./frontend
# This value is for documentation only — it cannot be injected at runtime.
backendApiUrl: "http://todo-backend:8000"

# CPU and memory resource requests/limits
resources:
  requests:
    cpu: 100m
    memory: 256Mi
  limits:
    cpu: 500m
    memory: 512Mi

# Liveness probe
livenessProbe:
  path: /
  initialDelaySeconds: 30
  periodSeconds: 30
  failureThreshold: 3

# Readiness probe
readinessProbe:
  path: /
  initialDelaySeconds: 20
  periodSeconds: 10
  failureThreshold: 3
```

---

## Kubernetes Deployment Template — Backend

```yaml
# charts/todo-backend/templates/deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "todo-backend.fullname" . }}
  labels:
    {{- include "todo-backend.labels" . | nindent 4 }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      {{- include "todo-backend.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "todo-backend.selectorLabels" . | nindent 8 }}
    spec:
      containers:
        - name: {{ .Chart.Name }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
          imagePullPolicy: {{ .Values.image.pullPolicy }}
          ports:
            - containerPort: {{ .Values.service.targetPort }}
          envFrom:
            - secretRef:
                name: {{ .Values.secretName }}
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
          livenessProbe:
            httpGet:
              path: {{ .Values.livenessProbe.path }}
              port: {{ .Values.service.targetPort }}
            initialDelaySeconds: {{ .Values.livenessProbe.initialDelaySeconds }}
            periodSeconds: {{ .Values.livenessProbe.periodSeconds }}
            failureThreshold: {{ .Values.livenessProbe.failureThreshold }}
          readinessProbe:
            httpGet:
              path: {{ .Values.readinessProbe.path }}
              port: {{ .Values.service.targetPort }}
            initialDelaySeconds: {{ .Values.readinessProbe.initialDelaySeconds }}
            periodSeconds: {{ .Values.readinessProbe.periodSeconds }}
            failureThreshold: {{ .Values.readinessProbe.failureThreshold }}
```

---

## Kubernetes Service Template — Backend (ClusterIP)

```yaml
# charts/todo-backend/templates/service.yaml
apiVersion: v1
kind: Service
metadata:
  name: todo-backend
  labels:
    {{- include "todo-backend.labels" . | nindent 4 }}
spec:
  type: {{ .Values.service.type }}
  selector:
    {{- include "todo-backend.selectorLabels" . | nindent 4 }}
  ports:
    - protocol: TCP
      port: {{ .Values.service.port }}
      targetPort: {{ .Values.service.targetPort }}
```

> **Note**: The Service name is hardcoded as `todo-backend` so the frontend can use
> `http://todo-backend:8000` as its backend URL via Kubernetes internal DNS.

---

## Kubernetes Deployment Template — Frontend

```yaml
# charts/todo-frontend/templates/deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "todo-frontend.fullname" . }}
  labels:
    {{- include "todo-frontend.labels" . | nindent 4 }}
spec:
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      {{- include "todo-frontend.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "todo-frontend.selectorLabels" . | nindent 8 }}
    spec:
      containers:
        - name: {{ .Chart.Name }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
          imagePullPolicy: {{ .Values.image.pullPolicy }}
          ports:
            - containerPort: {{ .Values.service.targetPort }}
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
          livenessProbe:
            httpGet:
              path: {{ .Values.livenessProbe.path }}
              port: {{ .Values.service.targetPort }}
            initialDelaySeconds: {{ .Values.livenessProbe.initialDelaySeconds }}
            periodSeconds: {{ .Values.livenessProbe.periodSeconds }}
            failureThreshold: {{ .Values.livenessProbe.failureThreshold }}
          readinessProbe:
            httpGet:
              path: {{ .Values.readinessProbe.path }}
              port: {{ .Values.service.targetPort }}
            initialDelaySeconds: {{ .Values.readinessProbe.initialDelaySeconds }}
            periodSeconds: {{ .Values.readinessProbe.periodSeconds }}
            failureThreshold: {{ .Values.readinessProbe.failureThreshold }}
```

---

## Kubernetes Service Template — Frontend (NodePort)

```yaml
# charts/todo-frontend/templates/service.yaml
apiVersion: v1
kind: Service
metadata:
  name: todo-frontend
  labels:
    {{- include "todo-frontend.labels" . | nindent 4 }}
spec:
  type: {{ .Values.service.type }}
  selector:
    {{- include "todo-frontend.selectorLabels" . | nindent 4 }}
  ports:
    - protocol: TCP
      port: {{ .Values.service.port }}
      targetPort: {{ .Values.service.targetPort }}
      {{- if .Values.service.nodePort }}
      nodePort: {{ .Values.service.nodePort }}
      {{- end }}
```

---

## _helpers.tpl Template

```
{{/* charts/todo-backend/templates/_helpers.tpl */}}
{{- define "todo-backend.fullname" -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "todo-backend.labels" -}}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion }}
{{- end }}

{{- define "todo-backend.selectorLabels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
```

---

## Deployment Lifecycle

```
Pre-requisites (operator)
├── kubectl create secret generic todo-secrets --from-literal=...
├── minikube image load todo-backend:latest
└── minikube image load todo-frontend:latest
         │
         ▼
helm upgrade --install todo-backend ./charts/todo-backend
         │
         ▼ (ClusterIP service named "todo-backend" created)
helm upgrade --install todo-frontend ./charts/todo-frontend
         │
         ▼
kubectl get pods (both Running 1/1)
         │
         ▼
minikube service todo-frontend --url
         │
         ▼
Browser: http://<minikube-ip>:<nodeport>
         │
         ▼
Full application accessible (login → tasks → AI chatbot)
```

---

## Secret Reference Contract

The Kubernetes Secret `todo-secrets` MUST contain exactly these keys before deployment:

| Key | Required By | Notes |
|-----|------------|-------|
| `DATABASE_URL` | Backend pod (envFrom) | Neon PostgreSQL connection string |
| `JWT_SECRET` | Backend pod (envFrom) | JWT signing secret |
| `OPENAI_API_KEY` | Backend pod (envFrom) | OpenAI/Groq API key |

The frontend pod does NOT use `todo-secrets` — its configuration is baked at build time.
