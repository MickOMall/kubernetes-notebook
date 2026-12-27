# Demo 07 - Pod Security Admission

## Overview

This demonstration explores Kubernetes Pod Security Admission (PSA)
and the enforcement of Pod Security Standards (PSS) at the
namespace level.

The lab evaluates three security profiles and three admission
control modes through practical workload deployment, policy
violations, and container-level security verification.

## Environment

- Platform: Killercoda
- Namespace: demo07
- Container image: ubuntu:24.04
- Tools: kubectl, Bash, Linux proc filesystem

## Security Profiles

| Profile | Description |
|---|---|
| Privileged | Unrestricted by Pod Security Standards |
| Baseline | Prevents common dangerous container configurations |
| Restricted | Requires stronger container security controls |

## Admission Modes

| Mode | Behavior |
|---|---|
| Enforce | Rejects noncompliant Pods |
| Warn | Allows admission while returning warnings |
| Audit | Adds violation information to API audit events |

## Demonstration Workflow

### 1. Privileged Profile

A privileged container was deployed under the Privileged profile.

Runtime inspection demonstrated:

- UID and GID of 0
- Extensive Linux capabilities
- NoNewPrivs set to 0
- Seccomp disabled

### 2. Baseline Enforcement

The namespace enforcement profile was changed to Baseline.

Kubernetes identified the existing privileged Pod as noncompliant.
The existing Pod was not automatically removed.

After deletion, an attempt to recreate the privileged Pod was
rejected. A standard Ubuntu Pod was successfully admitted.

### 3. Restricted Enforcement

The namespace enforcement profile was changed to Restricted.

The existing baseline Pod remained running. After deletion,
recreation was rejected for four security violations:

- Privilege escalation not disabled
- Linux capabilities not dropped
- Non-root execution not required
- Seccomp profile not configured

### 4. Restricted-Compliant Workload

A hardened Pod was deployed with:

- runAsNonRoot: true
- runAsUser: 1000
- runAsGroup: 1000
- allowPrivilegeEscalation: false
- capabilities.drop: ALL
- seccompProfile: RuntimeDefault

The Pod was successfully admitted.

Runtime testing confirmed seccomp filter mode and demonstrated
that writing to the root directory was denied by Linux permissions,
while writing to /tmp succeeded.

Restricted Pod Security Standards do not require a read-only
root filesystem.

### 5. Warning Mode

The namespace was configured with:

- enforce: baseline
- warn: restricted

The baseline Pod was admitted with Restricted security warnings.
The privileged Pod remained prohibited by Baseline enforcement.

### 6. Audit Mode

The namespace was configured with:

- enforce: baseline
- warn: privileged
- audit: restricted

The baseline Pod was admitted without Pod Security warnings.

Inspection of the API server manifest did not identify explicit
audit logging configuration flags. Audit policy configuration
was demonstrated, but recorded audit events were not independently
verified.

## Results

| Test | Result |
|---|---|
| Privileged Pod under Privileged enforcement | Accepted |
| Privileged Pod under Baseline enforcement | Rejected |
| Baseline Pod under Baseline enforcement | Accepted |
| Existing Pod after policy tightening | Retained |
| Baseline Pod under Restricted enforcement | Rejected |
| Hardened Pod under Restricted enforcement | Accepted |
| Baseline Pod under Restricted warning mode | Accepted with warning |
| Privileged Pod under combined enforcement and warning | Rejected |
| Baseline Pod under Restricted audit mode | Accepted |
| Persistent audit event verification | Not verified |

## Security Implications

Pod Security Admission establishes minimum workload security
requirements before Pod admission.

It complements, rather than replaces:

- Role-Based Access Control
- NetworkPolicies
- Container security contexts
- Secrets management
- Runtime security monitoring

Organizations can introduce stronger security requirements
incrementally through warning and audit modes before enabling
stricter enforcement.

## Repository Files

- privileged-pod.yaml
- baseline-pod.yaml
- restricted-pod.yaml
- commands.sh
- demo07-technical-writeup.tex
- demo07_technical_writeup.pdf

## References

- https://kubernetes.io/docs/concepts/security/pod-security-admission/
- https://kubernetes.io/docs/concepts/security/pod-security-standards/
- https://kubernetes.io/docs/tasks/debug/debug-cluster/audit/

## Author

Michael (Mick) O'Malley

December 2026
