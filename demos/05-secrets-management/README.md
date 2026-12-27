
# Demo 05 — Kubernetes Secrets Management, Credential Rotation, and RBAC

## Overview

This demonstration examines how Kubernetes Secrets are created, stored,
distributed, updated, and protected through Role-Based Access Control
(RBAC).

The lab compares environment variable injection with mounted Secret
volumes and demonstrates how credential rotation affects running
workloads.

## Environment

| Component | Configuration |
|---|---|
| Platform | Killercoda Kubernetes Playground |
| Namespace | demo05 |
| Container image | nginx:1.27 |
| Container runtime | containerd |
| Secret | db-secret |
| Secret type | Opaque |
| Environment Pod | secret-pod |
| Volume Pod | secret-volume-pod |
| ServiceAccount | secret-reader |

## Objectives

- Create and inspect Kubernetes Secrets.
- Demonstrate Base64 encoding and decoding.
- Inject credentials through environment variables.
- Mount credentials as read-only files.
- Observe Secret rotation and propagation.
- Restrict Secret access through RBAC.
- Identify security limitations and potential credential exposure.

## Architecture

```mermaid
flowchart TD
    A[Kubernetes API Server] --> B[db-secret]
    B --> C[Kubelet]
    C --> D[secret-pod]
    C --> E[secret-volume-pod]
    D --> F[Environment Variables]
    E --> G[Read-Only Secret Volume]
    H[secret-reader ServiceAccount] --> I[RoleBinding]
    I --> J[Role: get Secrets]
    J --> A
```

## Experiment 1 — Secret Creation and Inspection

An Opaque Secret named `db-secret` was created using `stringData`.

The Secret contained two demonstration credentials:

- username: admin
- password: demoPassword123

The `kubectl describe` command displayed the key names and byte
lengths without directly displaying their values.

Retrieving the resource in YAML format revealed Base64-encoded data:

```yaml
data:
  password: ZGVtb1Bhc3N3b3JkMTIz
  username: YWRtaW4=
```

Both values were successfully decoded using the Linux `base64` utility.

### Security Finding

Client-side `kubectl apply` preserved the original plaintext
`stringData` values in the following annotation:

`kubectl.kubernetes.io/last-applied-configuration`

This demonstrated that encoding Secret data does not guarantee
credential confidentiality.

## Experiment 2 — Environment Variable Injection

The `secret-pod` workload referenced `db-secret` through
`valueFrom.secretKeyRef`.

The container received the decoded credentials as environment
variables:

```text
DB_USERNAME=admin
DB_PASSWORD=demoPassword123
```

The Pod manifest referenced the Secret rather than embedding the
credential values directly.

Environment variables remain accessible to processes and users with
sufficient access to the container.

## Experiment 3 — Mounted Secret Volumes

A second Pod named `secret-volume-pod` mounted the same Secret at:

```text
/etc/db-secrets/
├── password
└── username
```

The credential files contained decoded plaintext values.

The Pod description confirmed the read-only mount:

```text
Mounts:
  /etc/db-secrets from secret-volume (ro)
```

Read-only mounting protects against modification through the mount,
but does not prevent unauthorized disclosure.

## Experiment 4 — Credential Rotation

The Secret password was changed to `RotatedPassword456`.

Both Pods remained running during the initial rotation.

| Stage | Environment Variable | Mounted File |
|---|---|---|
| Initial deployment | demoPassword123 | demoPassword123 |
| After Secret rotation | demoPassword123 | RotatedPassword456 |
| After environment Pod recreation | RotatedPassword456 | RotatedPassword456 |

The mounted Secret eventually reflected the updated password without
requiring Pod recreation.

The environment variable retained its original value until the
standalone Pod was recreated.

Final verification:

```text
NAME                READY   STATUS    RESTARTS   AGE
secret-pod          1/1     Running   0          5s
secret-volume-pod   1/1     Running   0          15m
```

The recreated environment Pod returned:

```text
admin
RotatedPassword456
```

This demonstrates the different update semantics of environment
variables and standard Secret volumes.

Applications consuming mounted credentials must still reread the
updated files to use the rotated values.

## Experiment 5 — RBAC Authorization

A ServiceAccount named `secret-reader` was created.

A namespace-scoped Role granted only the `get` verb on Secrets.
A RoleBinding associated the Role with the ServiceAccount.

Authorization was tested using Kubernetes impersonation.

| Operation | Observed Result |
|---|---|
| Get Secrets in demo05 | Allowed |
| List Secrets | Denied |
| Delete Secrets | Denied |
| Update Secrets | Denied |
| Get Pods | Denied |
| Get Secrets in default | Denied |

The ServiceAccount successfully retrieved `db-secret`, including its
encoded data and plaintext last-applied annotation.

After deleting the RoleBinding, authorization testing returned:

```text
no
```

An actual Secret retrieval attempt returned:

```text
Error from server (Forbidden): secrets "db-secret" is forbidden
```

The Role and ServiceAccount remained present, but the authorization
relationship was removed.

## Security Analysis

| Risk | Mitigation |
|---|---|
| Reversible Base64 encoding | Encryption at rest |
| Excessive Secret permissions | Least-privilege RBAC |
| Plaintext manifest annotations | Secure Secret provisioning |
| Runtime credential exposure | Workload isolation and restricted exec access |
| Stale environment credentials | Controlled restarts or reloadable Secret volumes |
| Indirect Secret access through Pod creation | Restrict workload creation and enforce admission policies |
| Long-lived credentials | Automated rotation and external Secret management |

Encryption at rest does not prevent credential exposure after a Secret
has been legitimately distributed to a workload.

Restricting direct Secret API access is insufficient when users can
create workloads that reference sensitive Secrets.

These additional risks were analyzed conceptually rather than
independently exploited during this demonstration.

## Limitations

- The lab used synthetic credentials in an ephemeral environment.
- Encryption at rest was not configured or independently verified.
- External Secret managers and KMS providers were not deployed.
- Secret volume propagation latency was not formally measured.
- The initial pre-RoleBinding authorization check was skipped.
- The RBAC Role allowed retrieval of any named Secret in demo05.
- Restricting access with resourceNames was discussed but not tested.
- Application-level credential reloading was not tested.

## Repository Files

- [Technical Write-up (PDF)](demo05_technical_writeup.pdf)
- [LaTeX Source](demo05-technical-writeup.tex)
- [Command Reference](commands.sh)
- [Secret Manifest](db-secret.yaml)
- [Environment Variable Pod](secret-pod.yaml)
- [Secret Volume Pod](secret-volume-pod.yaml)
- [ServiceAccount](serviceaccount.yaml)
- [Role](role.yaml)
- [RoleBinding](rolebinding.yaml)

## Key Takeaways

- Base64 is encoding, not encryption.
- Secret-backed environment variables are populated at container startup.
- Standard Secret volumes eventually reflect Secret updates.
- Read-only mounts do not provide confidentiality.
- RBAC controls direct API access to Secret resources.
- Revoking RBAC permissions does not invalidate previously retrieved
  credentials.
- Workload creation permissions can introduce indirect Secret exposure.

## References

- https://kubernetes.io/docs/concepts/configuration/secret/
- https://kubernetes.io/docs/concepts/security/secrets-good-practices/
- https://kubernetes.io/docs/reference/access-authn-authz/rbac/
- https://kubernetes.io/docs/tasks/administer-cluster/encrypt-data/

## Author

Michael (Mick) O'Malley

December 2026
