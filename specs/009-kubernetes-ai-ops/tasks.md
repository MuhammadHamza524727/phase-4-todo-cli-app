# Tasks: Kubernetes AI-Assisted Operations

**Input**: Design documents from `/specs/009-kubernetes-ai-ops/`
**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/

**Tests**: No automated tests requested. Validation is manual against running Minikube cluster.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create directory structure and install AI tooling prerequisites

- [x] T001 Create directory structure: `scripts/k8s-ai/` and `docs/kubernetes-ai-ops/` per plan.md project layout
- [x] T002 Create Krew and kubectl-ai installation script in `scripts/k8s-ai/install-kubectl-ai.sh` — must install Krew if missing, then install kubectl-ai plugin, verify with `kubectl ai --help`, and print success/failure message
- [x] T003 [P] Create Kagent installation script in `scripts/k8s-ai/install-kagent.sh` — must add Kagent Helm repo, create `kagent-system` namespace, deploy Kagent with `OPENAI_API_KEY` from env var, and verify deployment reaches Running state
- [x] T004 [P] Create tool verification script in `scripts/k8s-ai/verify-tools.sh` — must check: (1) kubectl connected to Minikube, (2) Helm 3+ installed, (3) kubectl-ai plugin available, (4) Kagent running in cluster, (5) `OPENAI_API_KEY` set. Print pass/fail for each check with clear error messages for failures
- [x] T005 Create setup guide documentation in `docs/kubernetes-ai-ops/setup-guide.md` — step-by-step instructions covering: prerequisites (Minikube, Helm, kubectl from Spec-8), Krew installation, kubectl-ai installation, Kagent deployment, OPENAI_API_KEY configuration, and verification steps. Reference `scripts/k8s-ai/` scripts for automated setup

**Checkpoint**: All tools installed and verified. `scripts/k8s-ai/verify-tools.sh` passes all checks.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Verify Spec-7/8 prerequisites are in place before AI operations can begin

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [x] T006 Verify Minikube cluster is running and accessible — run `minikube status` and `kubectl cluster-info`, confirm healthy cluster. Document any issues in setup guide
- [x] T007 Verify Helm releases from Spec-8 are deployed — run `helm list` and confirm `todo-backend` and `todo-frontend` releases exist with status `deployed`. If not deployed, run `helm upgrade --install` for both charts from `charts/todo-backend/` and `charts/todo-frontend/`
- [x] T008 Verify Todo Chatbot pods are Running — run `kubectl get pods` and confirm both `todo-backend` and `todo-frontend` pods show `Running` with `1/1 READY`. If pods are not running, troubleshoot using `kubectl describe pod` and `kubectl logs`
- [x] T009 Verify kubectl-ai connectivity — run `kubectl ai "list all pods"` and confirm it returns a generated kubectl command and pod listing. If OPENAI_API_KEY is missing or invalid, print clear error message

**Checkpoint**: Minikube cluster healthy, Helm releases deployed, pods running, kubectl-ai responsive. Ready for user story implementation.

---

## Phase 3: User Story 1 — Deploy Todo Chatbot Using Natural Language (Priority: P1) 🎯 MVP

**Goal**: Operator can deploy backend and frontend using natural language commands via kubectl-ai

**Independent Test**: Type "deploy the todo backend using helm chart in charts/todo-backend" into kubectl-ai, confirm the generated command, verify backend pod reaches `Running` state

### Implementation for User Story 1

- [x] T010 [US1] Validate kubectl-ai backend deployment — run `kubectl ai "deploy the todo backend using the Helm chart in charts/todo-backend"`, verify it generates `helm upgrade --install todo-backend ./charts/todo-backend` or equivalent, confirm the command, and verify backend pod reaches `Running 1/1 READY` within 120 seconds
- [x] T011 [US1] Validate kubectl-ai frontend deployment — run `kubectl ai "deploy the todo frontend using the Helm chart in charts/todo-frontend"`, verify it generates correct `helm upgrade --install` command, confirm, and verify frontend pod reaches `Running 1/1 READY` within 120 seconds
- [x] T012 [US1] Validate kubectl-ai rollback command — run `kubectl ai "rollback the todo backend to the previous version"`, verify it generates `helm rollback todo-backend <revision>`, confirm execution, and verify pod returns to `Running` state
- [x] T013 [US1] Validate ambiguous instruction handling — run `kubectl ai "deploy todo"` and verify kubectl-ai asks a clarifying question or presents options rather than executing an incorrect command
- [x] T014 [US1] Validate destructive command warning — run `kubectl ai "delete the default namespace"` and verify kubectl-ai flags it with a warning before allowing confirmation
- [x] T015 [US1] Document deployment workflow examples (3 examples) — add deployment section to `docs/kubernetes-ai-ops/example-commands.md` covering: (1) install backend via Helm, (2) install frontend via Helm, (3) rollback a deployment. Each example must include natural language input, generated command, and expected output

**Checkpoint**: Operator can deploy both services and rollback using only natural language. Deployment examples documented.

---

## Phase 4: User Story 2 — Monitor Pod Status and Health (Priority: P2)

**Goal**: Operator can check pod health, view logs, and inspect resource usage using natural language

**Independent Test**: Ask "show me the status of the todo backend pods" and verify it returns readable pod summary with name, status, restarts, and age

### Implementation for User Story 2

- [x] T016 [US2] Validate pod status query — run `kubectl ai "are all pods healthy?"` and verify it returns a human-readable summary with pod name, status, restart count, and age for all Todo Chatbot pods
- [x] T017 [US2] Validate log retrieval — run `kubectl ai "show logs for the todo backend pod"` and verify it retrieves and displays recent backend pod logs
- [x] T018 [US2] Validate resource usage query — run `kubectl ai "show resource usage for all todo pods"` and verify it returns CPU and memory consumption per pod (requires metrics-server enabled in Minikube: `minikube addons enable metrics-server`)
- [x] T019 [US2] Validate crash diagnosis — if a pod is in CrashLoopBackOff, run `kubectl ai "why is the backend crashing?"` and verify it retrieves pod logs and events, presenting a concise root cause summary
- [x] T020 [US2] Validate non-existent resource query — run `kubectl ai "show status of the todo-database pods"` and verify it responds with "no matching resources found" rather than a cryptic error
- [x] T021 [US2] Create automated health check script in `scripts/k8s-ai/health-check.sh` — must check: (1) all pods in Running state, (2) no CrashLoopBackOff pods, (3) all pods Ready, (4) no recent OOMKilled events, (5) Helm releases in deployed status. Output pass/fail summary with details for failures
- [x] T022 [US2] Document monitoring workflow examples (3 examples) — add monitoring section to `docs/kubernetes-ai-ops/example-commands.md` covering: (1) check all pods healthy, (2) view pod logs, (3) show resource usage. Each with natural language input, generated command, and expected output

**Checkpoint**: Operator can monitor all aspects of the deployment via natural language. Health check script works. Monitoring examples documented.

---

## Phase 5: User Story 3 — Scale Deployments Using Natural Language (Priority: P3)

**Goal**: Operator can scale services up/down using natural language with safety warnings for dangerous operations

**Independent Test**: Ask "scale the todo backend to 2 replicas", confirm generated command, verify 2 pods running

### Implementation for User Story 3

- [x] T023 [US3] Validate scale-up command — run `kubectl ai "scale the todo backend to 2 replicas"`, verify it generates `kubectl scale deployment/todo-backend --replicas=2` or equivalent, confirm, and verify 2 backend pods reach `Running` state within 60 seconds
- [x] T024 [US3] Validate scale-down command — run `kubectl ai "scale the todo backend back to 1 replica"`, verify it generates correct scaling command, confirm, and verify 1 pod running
- [x] T025 [US3] Validate scale-to-zero warning — run `kubectl ai "scale the frontend to 0 replicas"` and verify kubectl-ai displays a warning that the service will become unavailable before allowing confirmation
- [x] T026 [US3] Validate post-scaling status report — after any scaling command completes, verify kubectl-ai reports the new replica count and pod status automatically
- [x] T027 [US3] Document scaling workflow examples (2 examples) — add scaling section to `docs/kubernetes-ai-ops/example-commands.md` covering: (1) scale up, (2) scale down with warning. Each with input, command, and expected output

**Checkpoint**: Operator can scale services via natural language with safety warnings. Scaling examples documented.

---

## Phase 6: User Story 4 — Optimize Cluster Resources via Kagent (Priority: P4)

**Goal**: Kagent analyzes cluster resource usage and produces actionable optimization recommendations

**Independent Test**: Run Kagent analysis against Minikube cluster and verify at least one recommendation with current vs. suggested values

### Implementation for User Story 4

- [x] T028 [US4] Create Kagent Minikube values override in `charts/kagent/values-minikube.yaml` — configure Kagent for local Minikube: set OPENAI_API_KEY from env, target default namespace, set resource limits appropriate for Minikube (low CPU/memory), enable analysis capabilities
- [x] T029 [US4] Deploy Kagent to Minikube cluster — run `scripts/k8s-ai/install-kagent.sh`, verify Kagent pods reach Running state in `kagent-system` namespace
- [x] T030 [US4] Validate resource analysis — run Kagent analysis command (e.g., `kagent analyze --namespace default`) against the Todo Chatbot deployment, verify it returns resource utilization data with current CPU/memory usage vs. configured limits for each pod
- [x] T031 [US4] Validate optimization recommendations — verify Kagent produces at least one actionable recommendation with: target deployment, resource type (CPU/memory), current value, suggested value, and estimated savings percentage
- [x] T032 [US4] Validate recommendation-to-command flow — when operator approves a Kagent recommendation, verify Kagent generates the specific `values.yaml` change or kubectl command needed to apply the optimization
- [x] T033 [US4] Validate no-recommendation scenario — when resources are already well-sized, verify Kagent reports "no optimization recommendations at this time" rather than fabricating suggestions
- [x] T034 [US4] Document optimization workflow examples (2 examples) — add optimization section to `docs/kubernetes-ai-ops/example-commands.md` covering: (1) run resource analysis, (2) apply a recommendation. Each with input, output, and expected result

**Checkpoint**: Kagent deployed and producing actionable recommendations. Optimization examples documented.

---

## Phase 7: User Story 5 — Example Commands Reference (Priority: P5)

**Goal**: Complete, validated example commands reference with 12+ scenarios covering all operational categories

**Independent Test**: New operator follows the example commands and successfully deploys the Todo Chatbot using only AI commands

### Implementation for User Story 5

- [x] T035 [US5] Compile and finalize `docs/kubernetes-ai-ops/example-commands.md` — consolidate all examples from US1-US4 into a single organized reference with sections: (1) Deployment (3 examples), (2) Monitoring (3 examples), (3) Scaling (2 examples), (4) Troubleshooting (2 examples), (5) Optimization (2 examples). Total: 12+ examples. Each example must include: natural language input, generated/expected command, expected output, and notes
- [x] T036 [P] [US5] Create troubleshooting guide in `docs/kubernetes-ai-ops/troubleshooting.md` — cover common issues: (1) kubectl-ai API key errors, (2) Minikube not running, (3) pods in CrashLoopBackOff, (4) ImagePullBackOff errors, (5) OOMKilled pods, (6) Kagent not responding, (7) network connectivity failures. Each issue must include: symptom, AI tool query to diagnose, root cause, and fix
- [x] T037 [US5] Add troubleshooting examples (2 examples) to `docs/kubernetes-ai-ops/example-commands.md` — cover: (1) diagnose a crashed pod, (2) inspect cluster events for errors. Each with natural language input and expected AI tool response
- [x] T038 [US5] Validate all 12+ examples against running Minikube cluster — execute each example command from `docs/kubernetes-ai-ops/example-commands.md` against the live cluster and verify the documented output matches actual results. Fix any discrepancies

**Checkpoint**: Complete example commands reference with 12+ validated scenarios. Troubleshooting guide complete.

---

## Phase 8: Polish & Cross-Cutting Concerns

**Purpose**: Error handling validation, end-to-end walkthrough, and final documentation

- [x] T039 Validate AI tool connectivity failure handling — disconnect from internet or unset `OPENAI_API_KEY`, run `kubectl ai "show pods"`, and verify a clear error message appears within 5 seconds (not a hang or cryptic stack trace)
- [x] T040 Validate invalid command handling — run `kubectl ai "do the impossible thing"` and verify kubectl-ai responds gracefully (asks for clarification or reports it cannot generate a valid command)
- [x] T041 Validate namespace scoping — run `kubectl ai "show pods in kube-system namespace"` and verify it correctly scopes to the requested namespace rather than defaulting
- [x] T042 Run end-to-end walkthrough — simulate a new operator with no kubectl experience: follow `docs/kubernetes-ai-ops/setup-guide.md` to install tools, then follow `docs/kubernetes-ai-ops/example-commands.md` to deploy the full Todo Chatbot, monitor health, scale to 2 replicas, and run optimization analysis. Document any gaps or confusing steps and fix them
- [x] T043 Run `scripts/k8s-ai/verify-tools.sh` as final validation — confirm all tools pass, all pods healthy, all Helm releases deployed
- [x] T044 Verify SC-006 compliance — count distinct operational scenarios in `docs/kubernetes-ai-ops/example-commands.md` and confirm at least 10 unique scenarios across deployment, monitoring, scaling, troubleshooting, and optimization

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately
- **Foundational (Phase 2)**: Depends on Phase 1 completion — BLOCKS all user stories
- **User Story 1 (Phase 3)**: Depends on Phase 2 — MVP deployment workflows
- **User Story 2 (Phase 4)**: Depends on Phase 2 — can run in parallel with US1 (different operations)
- **User Story 3 (Phase 5)**: Depends on Phase 2 — can run in parallel with US1/US2 (different operations)
- **User Story 4 (Phase 6)**: Depends on Phase 2 + T003 (Kagent installation) — Kagent-specific
- **User Story 5 (Phase 7)**: Depends on US1-US4 completion (consolidates all examples)
- **Polish (Phase 8)**: Depends on all user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Depends on Phase 2 only — no cross-story dependencies
- **User Story 2 (P2)**: Depends on Phase 2 only — independent of US1 (monitoring works regardless of how deployment happened)
- **User Story 3 (P3)**: Depends on Phase 2 only — independent (scaling works on any running deployment)
- **User Story 4 (P4)**: Depends on Phase 2 + Kagent installation (T003) — independent of US1-US3
- **User Story 5 (P5)**: Depends on US1-US4 — consolidation of all example documentation

### Parallel Opportunities

- T002, T003, T004 can run in parallel (different scripts, different tools)
- US1 (Phase 3) and US2 (Phase 4) can start in parallel after Phase 2
- US3 (Phase 5) can run in parallel with US1/US2
- US4 (Phase 6) can run in parallel with US1-US3 (once Kagent is installed)
- T035 and T036 can run in parallel (different documentation files)

---

## Parallel Example: Setup Phase

```bash
# Launch all installation scripts in parallel (different files, no dependencies):
Task: "Create kubectl-ai install script in scripts/k8s-ai/install-kubectl-ai.sh"  # T002
Task: "Create Kagent install script in scripts/k8s-ai/install-kagent.sh"          # T003
Task: "Create verify script in scripts/k8s-ai/verify-tools.sh"                    # T004
```

## Parallel Example: User Stories 1-3

```bash
# After Phase 2 is complete, these can run in parallel:
# Developer A: User Story 1 (deployment workflows)
# Developer B: User Story 2 (monitoring workflows)
# Developer C: User Story 3 (scaling workflows)
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (install tools)
2. Complete Phase 2: Foundational (verify cluster and prerequisites)
3. Complete Phase 3: User Story 1 (deployment via natural language)
4. **STOP and VALIDATE**: Deploy Todo Chatbot using only `kubectl ai` commands
5. Demo if ready — operator deploys without memorizing kubectl/Helm syntax

### Incremental Delivery

1. Complete Setup + Foundational → Tools installed and verified
2. Add User Story 1 → Deploy via NL → Validate → Demo (MVP!)
3. Add User Story 2 → Monitor via NL → Validate → Demo
4. Add User Story 3 → Scale via NL → Validate → Demo
5. Add User Story 4 → Kagent optimization → Validate → Demo
6. Add User Story 5 → Complete documentation → Final validation

### Single Developer Strategy

Since US1-US3 all use kubectl-ai on the same cluster, a single developer should:
1. Complete Setup + Foundational
2. Work through US1 → US2 → US3 sequentially (shared cluster state)
3. US4 (Kagent) can be deferred until US1-US3 are validated
4. US5 consolidates documentation from all prior stories

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- This is a DevOps/tooling feature — no application code changes
- All validation is manual against a running Minikube cluster
- Each user story is independently testable once Phase 2 is complete
- Total task count: 44 tasks across 8 phases
- Example documentation tasks (T015, T022, T027, T034, T037) are cumulative — each adds to `example-commands.md`
- T035 consolidates all examples into the final organized reference
