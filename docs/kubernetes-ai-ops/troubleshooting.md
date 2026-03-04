# Kubernetes AI Operations - Troubleshooting Guide

This guide addresses common issues when using AI-assisted Kubernetes operations with the Todo Chatbot deployment.

## Issue 1: kubectl-ai API Key Errors

**Symptom**:
- `kubectl ai` commands fail with authentication errors
- Messages like "Invalid API key" or "Authentication failed"
- AI tool responds with generic error messages

**AI Tool Query to Diagnose**:
```
kubectl ai "check if the AI plugin is configured properly"
```

**Root Cause**:
- `OPENAI_API_KEY` environment variable is not set
- API key is expired or invalid
- Network connectivity issues preventing API access

**Fix**:
1. Verify the API key is set:
   ```bash
   echo $OPENAI_API_KEY
   ```
2. If empty, set it:
   ```bash
   export OPENAI_API_KEY="your-valid-api-key"
   ```
3. Test the key separately with OpenAI API directly if needed
4. Ensure your account has sufficient credits/permissions

## Issue 2: Minikube Not Running

**Symptom**:
- `kubectl` commands fail with connection errors
- Messages like "The connection to the server localhost:8443 was refused"
- `kubectl cluster-info` fails

**AI Tool Query to Diagnose**:
```
kubectl ai "is the cluster running?"
```

**Root Cause**:
- Minikube cluster is stopped
- Wrong kubectl context selected

**Fix**:
1. Start Minikube:
   ```bash
   minikube start
   ```
2. Verify the correct context is selected:
   ```bash
   kubectl config current-context
   ```
3. If not pointing to minikube, switch:
   ```bash
   kubectl config use-context minikube
   ```

## Issue 3: Pods in CrashLoopBackOff

**Symptom**:
- Pods show `CrashLoopBackOff` status
- Application is not accessible
- Pod restart count keeps increasing

**AI Tool Query to Diagnose**:
```
kubectl ai "why is the todo backend pod crashing?"
```

**Root Cause**:
- Application startup failure (missing config, database connection, etc.)
- Resource constraints (insufficient memory/CPU)
- Image issues (incorrect entrypoint, missing dependencies)

**Fix**:
1. Check pod logs:
   ```bash
   kubectl logs -l app=todo-backend
   ```
2. Check pod events:
   ```bash
   kubectl describe pod -l app=todo-backend
   ```
3. Verify resource requests/limits:
   ```bash
   kubectl describe node
   ```
4. Increase resources if needed:
   ```bash
   kubectl patch deployment todo-backend -p '{"spec":{"template":{"spec":{"containers":[{"name":"backend","resources":{"requests":{"memory":"256Mi","cpu":"200m"},"limits":{"memory":"512Mi","cpu":"500m"}}}]}}}}'
   ```

## Issue 4: ImagePullBackOff Errors

**Symptom**:
- Pods show `ImagePullBackOff` status
- Event logs mention "Failed to pull image"
- Application fails to start

**AI Tool Query to Diagnose**:
```
kubectl ai "why can't the pods pull their images?"
```

**Root Cause**:
- Invalid image name or tag
- Private registry without proper credentials
- Image not available in the registry

**Fix**:
1. Check the image name in deployment:
   ```bash
   kubectl get deployment todo-backend -o yaml | grep image
   ```
2. Verify the image exists in your registry
3. For private registries, create and attach image pull secret:
   ```bash
   kubectl create secret docker-registry regcred --docker-server=<registry-url> --docker-username=<username> --docker-password=<password>
   kubectl patch deployment todo-backend -p '{"spec":{"template":{"spec":{"imagePullSecrets":[{"name":"regcred"}]}}}}'
   ```
4. For Minikube with local images, load them:
   ```bash
   minikube image load todo-backend:latest
   ```

## Issue 5: OOMKilled Pods

**Symptom**:
- Pods get terminated with "OOMKilled" reason
- Memory usage consistently near the limit
- Application becomes unresponsive before termination

**AI Tool Query to Diagnose**:
```
kubectl ai "which pods have been killed due to out of memory?"
```

**Root Cause**:
- Memory limits set too low for application needs
- Memory leak in the application
- High traffic causing increased memory usage

**Fix**:
1. Check current memory limits:
   ```bash
   kubectl describe pod -l app=todo-backend | grep -A 5 "Limits\|Requests"
   ```
2. Increase memory limits:
   ```bash
   kubectl patch deployment todo-backend -p '{"spec":{"template":{"spec":{"containers":[{"name":"backend","resources":{"limits":{"memory":"1Gi"},"requests":{"memory":"512Mi"}}}]}}}}'
   ```
3. Monitor memory usage over time to set appropriate limits

## Issue 6: Kagent Not Responding

**Symptom**:
- Kagent commands or analysis takes too long
- Kagent pods show error status
- No optimization recommendations appear

**AI Tool Query to Diagnose**:
```
kubectl ai "check the status of the Kagent pods"
```

**Root Cause**:
- API key not properly passed to Kagent
- Insufficient RBAC permissions
- Network connectivity issues

**Fix**:
1. Check Kagent pods status:
   ```bash
   kubectl get pods -n kagent-system
   ```
2. Check Kagent logs:
   ```bash
   kubectl logs -n kagent-system deployment/kagent-controller-manager
   ```
3. Verify API key is set in Kagent deployment:
   ```bash
   kubectl get secret -n kagent-system -o yaml | grep -A 10 kagent
   ```
4. Redeploy Kagent if needed:
   ```bash
   ./scripts/k8s-ai/install-kagent.sh
   ```

## Issue 7: Network Connectivity Failures

**Symptom**:
- AI commands hang or timeout
- Connection refused errors
- Slow response times

**AI Tool Query to Diagnose**:
```
kubectl ai "test network connectivity to the API"
```

**Root Cause**:
- Firewall blocking outbound connections
- Proxy configuration issues
- VPN interfering with connections

**Fix**:
1. Test basic connectivity:
   ```bash
   curl -I https://api.openai.com
   ```
2. Check proxy settings:
   ```bash
   echo $HTTP_PROXY
   echo $HTTPS_PROXY
   ```
3. If behind corporate firewall, configure proxy:
   ```bash
   export HTTP_PROXY=http://proxy.company.com:port
   export HTTPS_PROXY=http://proxy.company.com:port
   ```
4. Temporarily disable VPN if it's interfering with connections

## General Debugging Tips

1. **Verify Setup**: Always run `./scripts/k8s-ai/verify-tools.sh` to check the overall health of your AI tools setup.

2. **Check Health**: Use `./scripts/k8s-ai/health-check.sh` to run a comprehensive health check of your deployment.

3. **Enable Verbose Logging**: For more details, use verbose flags where available:
   ```bash
   kubectl ai "show pods" --verbose
   ```

4. **Fallback to Standard Commands**: If AI tools fail, fall back to standard kubectl commands for diagnosis:
   ```bash
   kubectl get pods -o wide
   kubectl describe pod <pod-name>
   kubectl logs <pod-name>
   ```

5. **Check AI Tool Logs**: Some AI tools provide their own diagnostic information:
   ```bash
   kubectl ai "show diagnostic info"
   ```

## When to Seek Help

If you encounter issues not covered in this guide:

1. Check the [example-commands.md](./example-commands.md) for similar scenarios
2. Review the [setup-guide.md](./setup-guide.md) to ensure proper configuration
3. Consult the official documentation for kubectl-ai and Kagent
4. Reach out to your DevOps team for cluster-specific issues