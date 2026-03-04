#!/bin/bash

# Install kubectl-ai plugin via Krew
# This script installs Krew (if missing) and then installs the kubectl-ai plugin
# Requires: kubectl, curl or wget

set -e  # Exit on any error

echo "=== Installing kubectl-ai plugin ==="

# Check if kubectl is installed
if ! command -v kubectl &> /dev/null; then
    echo "❌ ERROR: kubectl is not installed. Please install kubectl first."
    exit 1
fi

echo "✅ kubectl is installed: $(kubectl version --client --short)"

# Install Krew (kubectl plugin manager) if not already installed
if ! command -v kubectl-krew &> /dev/null; then
    echo "📦 Installing Krew (kubectl plugin manager)..."

    # Download the installation script
    if command -v curl &> /dev/null; then
        (
          set -x; cd "$(mktemp -d)" &&
          curl -fsSLO "https://github.com/kubernetes-sigs/krew/releases/latest/download/krew-linux_amd64.tar.gz" &&
          tar zxvf krew-linux_amd64.tar.gz &&
          KREW=./krew-"$(uname | tr '[:upper:]' '[:lower:]')"_amd64 &&
          "$KREW" install krew
        )
    elif command -v wget &> /dev/null; then
        (
          set -x; cd "$(mktemp -d)" &&
          wget -q "https://github.com/kubernetes-sigs/krew/releases/latest/download/krew-linux_amd64.tar.gz" &&
          tar zxvf krew-linux_amd64.tar.gz &&
          KREW=./krew-"$(uname | tr '[:upper:]' '[:lower:]')"_amd64 &&
          "$KREW" install krew
        )
    else
        echo "❌ ERROR: Neither curl nor wget is available. Please install one of them first."
        exit 1
    fi

    # Add Krew to PATH if not already there
    export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"
    echo "✅ Krew installed successfully"
else
    echo "✅ Krew is already installed"
fi

# Refresh PATH to ensure kubectl can find plugins
export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"

# Check if kubectl-ai plugin is already installed
if kubectl krew list | grep -q ai; then
    echo "✅ kubectl-ai plugin is already installed"
else
    echo "🤖 Installing kubectl-ai plugin..."
    kubectl krew install ai
    echo "✅ kubectl-ai plugin installed successfully"
fi

# Verify the installation
echo "🔍 Verifying kubectl-ai installation..."
if kubectl ai --help > /dev/null 2>&1; then
    echo "✅ kubectl-ai is working correctly"
    echo ""
    echo "You can now use kubectl-ai with commands like:"
    echo "  kubectl ai \"show me all pods\""
    echo "  kubectl ai \"describe the nginx deployment\""
    echo ""
    echo "Note: You'll need to configure an LLM provider to use the AI features."
    echo ""
    echo "For Groq (recommended - fast and free tier available):"
    echo "  export OPENAI_API_KEY='your-groq-api-key'"
    echo "  export OPENAI_BASE_URL='https://api.groq.com/openai/v1'"
    echo "  kubectl ai --llm-provider openai --model llama-3.3-70b-versatile 'show me all pods'"
    echo ""
    echo "For Gemini (default provider):"
    echo "  export GEMINI_API_KEY='your-gemini-api-key'"
    echo "  kubectl ai 'show me all pods'"
    echo ""
    echo "For OpenAI:"
    echo "  export OPENAI_API_KEY='your-openai-api-key'"
    echo "  kubectl ai --llm-provider openai 'show me all pods'"
    echo ""
    exit 0
else
    echo "❌ ERROR: kubectl-ai installation failed - could not run kubectl ai --help"
    exit 1
fi