# Kubernetes AI Operations Setup Guide

This guide walks you through setting up AI-assisted Kubernetes operations for the Todo Chatbot deployment using **kubectl-ai** and **Kagent**.

## Prerequisites

Before starting, ensure you have the following tools installed and configured:

1. **Minikube** - Local Kubernetes cluster (from Spec-8)
2. **Helm 3+** - Package manager for Kubernetes (from Spec-8)
3. **kubectl** - Kubernetes command-line tool (from Spec-8)
4. **OpenAI API Key** - Required for AI functionality

### Verify Prerequisites

First, verify your environment meets the requirements:

```bash
# Check Minikube
minikube status

# Check Helm
helm version

# Check kubectl
kubectl version --client

# Ensure you're connected to the Minikube cluster
kubectl config current-context
```

Your current context should show `minikube`.

## Step 1: Install kubectl-ai Plugin

The `kubectl-ai` plugin allows you to run natural language commands against your Kubernetes cluster.

### Automated Installation

Run the provided installation script:

```bash
chmod +x scripts/k8s-ai/install-kubectl-ai.sh
./scripts/k8s-ai/install-kubectl-ai.sh
```

### Manual Installation

If you prefer to install manually:

```bash
# Install Krew (kubectl plugin manager) first
(
  set -x; cd "$(mktemp -d)" &&
  OS="$(uname | tr '[:upper:]' '[:lower:]')" &&
  ARCH="$(uname -m | sed -e 's/x86_64/amd64/' -e 's/\(arm\)\(64\)\?.*/\1\2/' -e 's/aarch64$/arm64/')" &&
  KREW="krew-${OS}_${ARCH}.tar.gz" &&
  curl -fsSLO "https://github.com/kubernetes-sigs/krew/releases/latest/download/${KREW}" &&
  tar zxvf "${KREW}" --
  ./krew-"${OS}_${ARCH}" install krew
)

# Add Krew to your PATH
export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"

# Install the AI plugin
kubectl krew install ai

# Verify installation
kubectl ai --help
```

## Step 2: Configure LLM Provider

kubectl-ai supports multiple LLM providers. Configure one of the following:

### Option A: Groq (Recommended — fast, free tier available)

```bash
# Set Groq API key (get one at https://console.groq.com)
export OPENAI_API_KEY="your-groq-api-key"
export OPENAI_BASE_URL="https://api.groq.com/openai/v1"

# Usage with Groq:
kubectl ai --llm-provider openai --model llama-3.3-70b-versatile "show me all pods"
```

### Option B: Gemini (Default provider)

```bash
# Set Gemini API key (get one at https://aistudio.google.com/app/apikey)
export GEMINI_API_KEY="your-gemini-api-key"

# Usage with Gemini (default, no extra flags needed):
kubectl ai "show me all pods"
```

### Option C: OpenAI

```bash
# Set OpenAI API key (get one at https://platform.openai.com/api-keys)
export OPENAI_API_KEY="your-openai-api-key"

# Usage with OpenAI:
kubectl ai --llm-provider openai "show me all pods"
```

> **Security Note**: Never commit API keys to version control. Add them to `.env` and source before use.
> **PATH Note**: Ensure `~/.krew/bin` is in your PATH: `export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"`

## Step 3: Deploy Kagent (Optional but Recommended)

Kagent is an in-cluster AI agent that provides continuous monitoring and optimization recommendations.

### Automated Deployment

Run the provided installation script:

```bash
chmod +x scripts/k8s-ai/install-kagent.sh
./scripts/k8s-ai/install-kagent.sh
```

### Manual Deployment

```bash
# Add the Kagent Helm repository
helm repo add kagent https://kubernetes-ai.github.io/helm-charts

# Update Helm repositories
helm repo update

# Create the namespace
kubectl create namespace kagent-system

# Deploy Kagent with your API key
helm upgrade --install kagent kagent/kagent \
  --namespace kagent-system \
  --set openai.apiKey=$OPENAI_API_KEY \
  --set resources.requests.cpu="100m" \
  --set resources.requests.memory="128Mi" \
  --set resources.limits.cpu="500m" \
  --set resources.limits.memory="512Mi" \
  --wait
```

## Step 4: Verify Installation

Run the verification script to ensure all tools are properly configured:

```bash
chmod +x scripts/k8s-ai/verify-tools.sh
./scripts/k8s-ai/verify-tools.sh
```

The script will check:
- ✅ kubectl connected to Minikube
- ✅ Helm 3+ installed
- ✅ kubectl-ai plugin available
- ✅ Kagent running in cluster (if deployed)
- ✅ OPENAI_API_KEY set
- ✅ Minikube cluster status

## Step 5: Quick Test

Test your setup with a simple natural language command:

```bash
# This should translate to 'kubectl get pods' and show your pods
kubectl ai "show me all pods"

# Try a more complex command
kubectl ai "describe the todo backend deployment"
```

## Example Commands

Once everything is set up, you can use natural language commands like:

- `kubectl ai "show me all pods in the default namespace"`
- `kubectl ai "scale the todo backend to 2 replicas"`
- `kubectl ai "what's wrong with the failing pod?"`
- `kubectl ai "show resource usage for all todo pods"`

## Troubleshooting

### Common Issues

1. **API Key Not Set**: Make sure `OPENAI_API_KEY` is exported in your current session
2. **Krew Not in PATH**: Add `~/.krew/bin` to your PATH: `export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"`
3. **Minikube Not Running**: Start Minikube: `minikube start`
4. **Rate Limits**: If you get rate limit errors, consider using a different OpenAI model or waiting before retrying

### Additional Verification

Run the health check script to verify your deployment health:

```bash
chmod +x scripts/k8s-ai/health-check.sh
./scripts/k8s-ai/health-check.sh
```

## Next Steps

With your AI-assisted Kubernetes operations set up, proceed to:

1. [Example Commands Reference](./example-commands.md) - Complete list of natural language commands
2. [Troubleshooting Guide](./troubleshooting.md) - Solutions for common issues

---

**Note**: This setup assumes you have successfully completed Specs 7 and 8 (Docker containerization and Helm deployment) which established the foundation for deploying the Todo Chatbot to Minikube.