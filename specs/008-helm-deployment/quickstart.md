# Quickstart: Helm Deployment on Minikube (Spec 008)

**Branch**: `008-helm-deployment` | **Date**: 2026-03-04

## Prerequisites

```bash
# 1. Install Helm (Windows — choose one method)
choco install kubernetes-helm        # Chocolatey
winget install Helm.Helm             # winget

# 2. Install Minikube (Windows)
choco install minikube               # Chocolatey
winget install Kubernetes.minikube   # winget

# 3. Verify
helm version
minikube version
kubectl version --client

# 4. Docker images must be built (from Spec 007)
docker images | grep todo
# Expected: todo-backend:latest  todo-frontend:latest
```

## Step 1: Start Minikube

```bash
minikube start --cpus 2 --memory 4096
minikube status  # host: Running, kubelet: Running, apiserver: Running
```

## Step 2: Load Docker Images into Minikube

```bash
minikube image load todo-backend:latest
minikube image load todo-frontend:latest

# Verify
minikube image ls | grep todo
```

## Step 3: Create Kubernetes Secret

```bash
# Get values from .env file (never commit these values)
kubectl create secret generic todo-secrets \
  --from-literal=DATABASE_URL="<your-DATABASE_URL>" \
  --from-literal=JWT_SECRET="<your-JWT_SECRET>" \
  --from-literal=OPENAI_API_KEY="<your-OPENAI_API_KEY>"

# Verify (should not show actual values)
kubectl get secret todo-secrets
kubectl describe secret todo-secrets
```

## Step 4: Lint the Charts

```bash
helm lint ./charts/todo-backend
helm lint ./charts/todo-frontend
# Expected: 1 chart(s) linted, 0 chart(s) failed
```

## Step 5: Deploy Backend

```bash
helm upgrade --install todo-backend ./charts/todo-backend \
  --values ./charts/todo-backend/values.yaml \
  --wait --timeout 120s

# Verify
kubectl get pods -l app.kubernetes.io/name=todo-backend
# Expected: todo-backend-<hash>   1/1   Running   0   <age>

kubectl logs -l app.kubernetes.io/name=todo-backend --tail=20
```

## Step 6: Deploy Frontend

```bash
# IMPORTANT: The frontend image must have been built with the correct backend URL:
# docker build --build-arg NEXT_PUBLIC_API_BASE_URL=http://todo-backend:8000 \
#              -t todo-frontend:latest ./frontend
# Then: minikube image load todo-frontend:latest

helm upgrade --install todo-frontend ./charts/todo-frontend \
  --values ./charts/todo-frontend/values.yaml \
  --wait --timeout 120s

# Verify
kubectl get pods -l app.kubernetes.io/name=todo-frontend
# Expected: todo-frontend-<hash>   1/1   Running   0   <age>
```

## Step 7: Access the Application

```bash
# Get the frontend URL
minikube service todo-frontend --url
# Returns: http://<minikube-ip>:<nodeport>

# Open in browser or test with curl
curl -s -o /dev/null -w "%{http_code}" http://<minikube-ip>:<nodeport>
# Expected: 200
```

## Step 8: Validate Both Services Running

```bash
kubectl get pods
# Expected output:
# NAME                             READY   STATUS    RESTARTS   AGE
# todo-backend-<hash>              1/1     Running   0          2m
# todo-frontend-<hash>             1/1     Running   0          1m

kubectl get services
# Expected:
# todo-backend    ClusterIP   <cluster-ip>   <none>   8000/TCP
# todo-frontend   NodePort    <cluster-ip>   <none>   3000:30080/TCP
```

## Validation Checklist

- [ ] `helm lint` passes on both charts (0 errors)
- [ ] `todo-secrets` Kubernetes Secret created
- [ ] Both images loaded: `minikube image ls | grep todo`
- [ ] Backend pod: `Running 1/1`
- [ ] Frontend pod: `Running 1/1`
- [ ] `minikube service todo-frontend --url` returns accessible URL
- [ ] Login page loads in browser
- [ ] Login and task management work end-to-end
- [ ] AI chatbot responds correctly

## Troubleshooting

**ImagePullBackOff**
```bash
kubectl describe pod <pod-name>  # check Events section
# If: "image not found" → re-run: minikube image load todo-backend:latest
# Check imagePullPolicy: Never is set in values.yaml
```

**CrashLoopBackOff (backend)**
```bash
kubectl logs <backend-pod>  # check for missing env var errors
# Likely: DATABASE_URL not in todo-secrets
# Fix: kubectl delete secret todo-secrets && kubectl create secret ...
```

**Pod stuck in Pending**
```bash
kubectl describe pod <pod-name>  # check Events
# Likely: "secret not found" → create todo-secrets first
# Or: insufficient resources → check minikube resource allocation
```

**Frontend can't reach backend**
```bash
# Check: was the frontend image built with correct NEXT_PUBLIC_API_BASE_URL?
# Rebuild: docker build --build-arg NEXT_PUBLIC_API_BASE_URL=http://todo-backend:8000 ...
# Then reload: minikube image load todo-frontend:latest
# Redeploy: helm upgrade todo-frontend ./charts/todo-frontend
```

**Rollback a failed deployment**
```bash
helm history todo-backend          # list revisions
helm rollback todo-backend 1       # roll back to revision 1
kubectl get pods                   # confirm recovery
```

## Helm Release Management

```bash
# View status
helm status todo-backend
helm status todo-frontend

# View history
helm history todo-backend

# Uninstall (clean up)
helm uninstall todo-backend
helm uninstall todo-frontend
kubectl delete secret todo-secrets

# Stop Minikube
minikube stop
```
