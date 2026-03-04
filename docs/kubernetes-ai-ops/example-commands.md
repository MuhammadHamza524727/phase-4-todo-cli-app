# Kubernetes AI Operations - Example Commands Reference

This document provides practical examples of natural language commands for AI-assisted Kubernetes operations on the Todo Chatbot deployment. Each example includes the natural language input, expected AI-generated command, and expected output.

## 1. Deployment Operations

### Example 1: Deploy Todo Backend
- **Natural Language Input**: `"deploy the todo backend using the Helm chart in charts/todo-backend"`
- **Expected AI Command**: `helm upgrade --install todo-backend ./charts/todo-backend --wait`
- **Expected Output**:
  ```
  Release "todo-backend" has been upgraded. Happy Helming!
  NAME: todo-backend
  LAST DEPLOYED: [timestamp]
  NAMESPACE: default
  STATUS: deployed
  REVISION: [number]
  ```
- **Notes**: The AI tool will confirm the command before execution. The `--wait` flag ensures the command waits for deployment completion.

### Example 2: Deploy Todo Frontend
- **Natural Language Input**: `"install the todo frontend Helm chart from charts/todo-frontend"`
- **Expected AI Command**: `helm upgrade --install todo-frontend ./charts/todo-frontend --wait`
- **Expected Output**: Similar to backend deployment with frontend-specific details
- **Notes**: The AI may ask for confirmation before installing or upgrading the release.

### Example 3: Rollback Deployment
- **Natural Language Input**: `"rollback the todo backend to the previous version"`
- **Expected AI Command**: `helm rollback todo-backend --wait`
- **Expected Output**:
  ```
  Rolled back todo-backend to revision [previous-number]
  ```
- **Notes**: The AI will warn about rolling back and confirm before executing.

## 2. Monitoring Operations

### Example 4: Check Pod Health
- **Natural Language Input**: `"are all pods healthy?"`
- **Expected AI Command**: `kubectl get pods -o wide`
- **Expected Output**:
  ```
  NAME                           READY   STATUS    RESTARTS   AGE
  todo-backend-7d5b8c9c4-xl2v9   1/1     Running   0          5m
  todo-frontend-6b7g8h9j2-kp3n4  1/1     Running   0          5m
  ```
- **Notes**: The AI will summarize the status in natural language after retrieving the data.

### Example 5: View Pod Logs
- **Natural Language Input**: `"show me the logs for the todo backend pod"`
- **Expected AI Command**: `kubectl logs -l app=todo-backend --tail=20`
- **Expected Output**: Last 20 lines of logs from the backend pod
- **Notes**: The AI may use labels to identify the correct pod instead of requiring the exact pod name.

### Example 6: Resource Usage
- **Natural Language Input**: `"show resource usage for all todo pods"`
- **Expected AI Command**: `kubectl top pods -l app in (todo-backend,todo-frontend)`
- **Expected Output**:
  ```
  NAME                CPU(cores)   MEMORY(bytes)
  todo-backend        10m          25Mi
  todo-frontend       8m           30Mi
  ```
- **Notes**: Requires metrics-server to be enabled in Minikube: `minikube addons enable metrics-server`

## 3. Scaling Operations

### Example 7: Scale Up Deployment
- **Natural Language Input**: `"scale the todo backend to 3 replicas"`
- **Expected AI Command**: `kubectl scale deployment/todo-backend --replicas=3`
- **Expected Output**: `deployment.apps/todo-backend scaled`
- **Notes**: The AI will confirm the scaling operation before executing.

### Example 8: Scale Down Deployment
- **Natural Language Input**: `"scale the frontend to 1 replica"`
- **Expected AI Command**: `kubectl scale deployment/todo-frontend --replicas=1`
- **Expected Output**: `deployment.apps/todo-frontend scaled`
- **Notes**: The AI may warn if scaling down could impact availability.

## 4. Troubleshooting Operations

### Example 9: Diagnose Crashing Pod
- **Natural Language Input**: `"why is the backend pod crashing?"`
- **Expected AI Command**: Combination of `kubectl logs` and `kubectl describe pod`
- **Expected Output**: Relevant log entries and pod events that indicate the cause of crashes
- **Notes**: The AI will analyze logs and events to provide a natural language explanation of the issue.

### Example 10: Check Cluster Events
- **Natural Language Input**: `"show me recent events in the cluster"`
- **Expected AI Command**: `kubectl get events --sort-by='.lastTimestamp' --field-selector type!=Normal`
- **Expected Output**: Recent warning/error events in the cluster
- **Notes**: The AI filters out normal events to focus on potentially problematic ones.

## 5. Optimization Operations

### Example 11: Analyze Resource Usage
- **Natural Language Input**: `"analyze resource usage and suggest optimizations"`
- **Expected AI Command**: Kagent-specific command to analyze deployments
- **Expected Output**:
  ```
  Optimization Recommendations:
  1. todo-backend: Reduce CPU limit from 500m to 200m (estimated 40% savings)
  2. todo-frontend: Reduce memory request from 256Mi to 128Mi (estimated 25% savings)
  ```
- **Notes**: Requires Kagent to be deployed in the cluster.

### Example 12: Apply Optimization Recommendation
- **Natural Language Input**: `"apply the CPU limit reduction for todo-backend"`
- **Expected AI Command**: Generates specific values.yaml changes or patch commands
- **Expected Output**: Updated deployment with new resource limits applied
- **Notes**: The AI will show the exact changes to be made before confirmation.

## 6. Advanced Operations

### Example 13: Check Service Connectivity
- **Natural Language Input**: `"can I reach the todo frontend service?"`
- **Expected AI Command**: Combination of `kubectl get svc` and possibly `kubectl port-forward`
- **Expected Output**: Service details and connectivity test results
- **Notes**: The AI may suggest port forwarding to test connectivity locally.

### Example 14: Describe Deployment Configuration
- **Natural Language Input**: `"describe the todo backend deployment configuration"`
- **Expected AI Command**: `kubectl describe deployment todo-backend`
- **Expected Output**: Full deployment configuration including replicas, selectors, containers, and resource limits
- **Notes**: The AI may summarize the key configuration elements in natural language.

### Example 15: Update Image Version
- **Natural Language Input**: `"update the todo backend to use image version 1.2.3"`
- **Expected AI Command**: `kubectl set image deployment/todo-backend *=todo-backend:v1.2.3`
- **Expected Output**: `deployment.apps/todo-backend image updated`
- **Notes**: The AI will confirm the image change before applying.

## Best Practices

1. **Always Confirm**: The AI tools will show generated commands before execution. Review them carefully.
2. **Start Simple**: Begin with read-only operations (status checks) before attempting modifications.
3. **Use Labels**: When possible, refer to resources by labels rather than specific names for better flexibility.
4. **Namespace Awareness**: Specify namespaces when working across different environments.
5. **Safety Warnings**: Pay attention to warnings for destructive operations like scaling to zero or deleting resources.

## Limitations

- Natural language processing may occasionally misinterpret complex requests
- The AI tools require an active internet connection to access the AI backend
- Some complex Kubernetes operations may require traditional kubectl commands
- Always verify critical operations in a test environment first