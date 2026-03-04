# Quickstart: Kubernetes AI-Assisted Operations

**Feature**: 009-kubernetes-ai-ops
**Prerequisites**: Spec-7 (Docker images), Spec-8 (Helm charts deployed on Minikube)

## Prerequisites Check

Before starting, verify these are in place:

1. Minikube is running: `minikube status`
2. Helm charts deployed: `helm list` (should show `todo-backend` and `todo-frontend`)
3. Pods are running: `kubectl get pods`
4. OpenAI API key available: `echo $OPENAI_API_KEY`

## Step 1: Install Krew (kubectl plugin manager)

```bash
# Install Krew (if not already installed)
(
  set -x; cd "$(mktemp -d)" &&
  OS="$(uname | tr '[:upper:]' '[:lower:]')" &&
  ARCH="$(uname -m | sed -e 's/x86_64/amd64/' -e 's/aarch64/arm64/')" &&
  KREW="krew-${OS}_${ARCH}" &&
  curl -fsSLO "https://github.com/kubernetes-sigs/krew/releases/latest/download/${KREW}.tar.gz" &&
  tar zxvf "${KREW}.tar.gz" &&
  ./"${KREW}" install krew
)

# Add to PATH
export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"

# Verify
kubectl krew version
```

## Step 2: Install kubectl-ai

```bash
# Install via Krew
kubectl krew install ai

# Verify installation
kubectl ai --help

# Set OpenAI API key
export OPENAI_API_KEY="your-api-key-here"
```

## Step 3: Install Kagent

```bash
# Install Kagent CLI
# Option A: Via Helm (in-cluster agent)
helm repo add kagent https://kagent-dev.github.io/kagent/
helm repo update
helm install kagent kagent/kagent \
  --namespace kagent-system \
  --create-namespace \
  --set openai.apiKey=$OPENAI_API_KEY

# Option B: CLI-only (standalone)
# Download from https://github.com/kagent-dev/kagent/releases
```

## Step 4: Verify AI Tools

```bash
# Test kubectl-ai with a read-only query
kubectl ai "show me all pods in the default namespace"

# Test Kagent connectivity
kagent status
```

## Step 5: Try Example Commands

### Deploy
```bash
kubectl ai "deploy the todo backend using helm chart in charts/todo-backend"
```

### Monitor
```bash
kubectl ai "are all pods healthy?"
kubectl ai "show logs for the todo backend pod"
```

### Scale
```bash
kubectl ai "scale the todo backend to 2 replicas"
```

### Optimize
```bash
kagent analyze --namespace default
```

## Troubleshooting

| Problem | Solution |
|---------|----------|
| `kubectl ai` not found | Re-install Krew, ensure `~/.krew/bin` is in PATH |
| API key error | Verify `OPENAI_API_KEY` is set and valid |
| Kagent can't reach cluster | Run `kubectl cluster-info` to verify Minikube is running |
| Commands generate wrong output | Try being more specific in natural language input |
