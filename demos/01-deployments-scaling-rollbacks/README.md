
# Demo 01 — Deployment Lifecycle, Self-Healing, and Rollback Recovery

**Author:** Michael (Mick) O'Malley  
**Date:** December 2026  
**Environment:** Killercoda Kubernetes Sandbox

## Overview

This practical demonstration investigates how Kubernetes manages
application workloads through declarative configuration,
ReplicaSet reconciliation, horizontal scaling, rolling updates,
and rollback recovery.

An NGINX Deployment was subjected to intentional Pod deletion,
scaling operations, application version changes, and a failed
container image deployment to observe Kubernetes controller
behavior and workload resilience.

## Objectives

- Create and manage namespace-scoped Kubernetes resources.
- Understand Deployment, ReplicaSet, and Pod relationships.
- Observe automated Pod replacement.
- Perform horizontal scaling.
- Execute rolling application updates.
- Investigate image retrieval failures.
- Restore a previous working Deployment revision.
- Understand the security implications of workload lifecycle management.

## Environment

| Component | Configuration |
|---|---|
| Namespace | `demo01` |
| Deployment | `web` |
| Container | `nginx` |
| Initial image | `nginx:1.27` |
| Updated image | `nginx:1.28` |
| Intentional failure | `nginx:1000` |
| Update strategy | RollingUpdate |
| Maximum surge | 25% |
| Maximum unavailable | 25% |

## Architecture

```mermaid
flowchart TD
    A[Operator / kubectl] --> B[API Server]
    B <--> C[etcd]
    B <--> D[Deployment Controller]
    D --> E[ReplicaSet Controller]
    E --> F[Pod 1]
    E --> G[Pod 2]
    E --> H[Pod 3]
```

This is a simplified logical representation.
Controllers communicate through the Kubernetes API.
The scheduler and kubelet are omitted for clarity.

## Demonstration 1 — Namespace and Deployment Creation

```bash
kubectl create namespace demo01

kubectl create deployment web \
  --image=nginx:1.27 \
  -n demo01

kubectl get deployments -n demo01
```

The initial Deployment reached one available replica.

The desired replica count was subsequently increased to three.

```bash
kubectl scale deployment web \
  --replicas=3 \
  -n demo01
```

Expected state:

```text
NAME   READY   UP-TO-DATE   AVAILABLE
web    3/3     3            3
```

## Demonstration 2 — Automated Pod Recovery

One of the three running Pods was intentionally deleted.

```bash
kubectl get pods -n demo01

kubectl delete pod web-69c6f74b8b-fz49r \
  -n demo01

kubectl get pods -n demo01
```

The ReplicaSet automatically created a replacement Pod.

Observed output following replacement:

```text
NAME                   READY   STATUS
web-69c6f74b8b-grvvp   1/1     Running
web-69c6f74b8b-hhrsk   1/1     Running
web-69c6f74b8b-z9jjn   1/1     Running
```

The desired replica count remained three throughout the operation.

Pod names are specific to the original laboratory session
and will differ when reproducing the exercise.

## Demonstration 3 — Horizontal Scaling

```bash
kubectl scale deployment web \
  --replicas=5 \
  -n demo01

kubectl get pods -n demo01

kubectl scale deployment web \
  --replicas=2 \
  -n demo01

kubectl get pods -n demo01
```

| Operation | Desired Replicas | Observed Running Pods |
|---|---:|---:|
| Initial creation | 1 | 1 |
| Initial scaling | 3 | 3 |
| Scale up | 5 | 5 |
| Scale down | 2 | 2 |

Scaling modified the replica count without changing
the Deployment's Pod template or creating a new
ReplicaSet revision.

## Demonstration 4 — Rolling Update

The container image was updated from NGINX 1.27 to 1.28.

```bash
kubectl set image deployment/web \
  nginx=nginx:1.28 \
  -n demo01

kubectl rollout status deployment/web -n demo01

kubectl get replicasets -n demo01

kubectl rollout history deployment/web -n demo01
```

Observed ReplicaSets:

```text
NAME             DESIRED   CURRENT   READY
web-69c6f74b8b   0         0         0
web-6f9bcdc979   2         2         2
```

The previous ReplicaSet was scaled to zero while the
updated ReplicaSet maintained two healthy Pods.

With two desired replicas:

- `maxSurge: 25%` permits one additional replica.
- `maxUnavailable: 25%` rounds down to zero.

These constraints explain the observed rolling update sequence.

## Demonstration 5 — Intentional Deployment Failure

An intentionally invalid image tag was introduced.

```bash
kubectl set image deployment/web \
  nginx=nginx:1000 \
  -n demo01

kubectl get pods -n demo01
```

Observed output:

```text
NAME                   READY   STATUS
web-5694d9d447-bx7mh   0/1     ImagePullBackOff
web-6f9bcdc979-d25qx   1/1     Running
web-6f9bcdc979-pm987   1/1     Running
```

The updated Pod could not retrieve its container image.
The two previous healthy Pods remained running.

Kubernetes did not automatically roll back the
unsuccessful Deployment.

## Demonstration 6 — Rollback Recovery

```bash
kubectl rollout undo deployment/web -n demo01

kubectl rollout status deployment/web -n demo01

kubectl describe deployment web -n demo01
```

Final observed state:

```text
Image: nginx:1.28
Revision: 4

2 desired
2 updated
2 total
2 available
0 unavailable
```

The Deployment successfully returned to its previous working
Pod template without replacing the two existing healthy Pods.

## Revision History

| Revision | Image | Operation |
|---|---|---|
| 1 | nginx:1.27 | Initial Deployment |
| 2 | nginx:1.28 | Successful rolling update |
| 3 | nginx:1000 | Failed image deployment |
| 4 | nginx:1.28 | Rollback recovery |

Revision 3 is inferred from the observed update sequence.
Revision 4 was confirmed in the final Deployment description.

## Key Technical Takeaways

- Deployments manage ReplicaSets.
- ReplicaSets maintain the desired number of matching Pods.
- The scheduler assigns Pods to nodes.
- The kubelet manages assigned workloads on a node.
- Scaling changes replica counts rather than Pod templates.
- Image updates modify the Pod template and trigger a rollout.
- Failed image retrieval may produce ImagePullBackOff.
- Old ReplicaSets retain previous Pod templates for rollback.
- Standard Kubernetes Deployments do not automatically roll back
  unsuccessful updates.

## Security Relevance

This demonstration establishes operational fundamentals relevant
to Kubernetes security engineering:

- Workload availability and resilience.
- Controlled deployment of security patches.
- Recovery from unsuccessful software updates.
- Container image integrity and supply-chain security.
- Access control over infrastructure modifications.
- Operational troubleshooting and observability.

A namespace provides resource organization but does not
independently enforce network isolation.

## Reproducing the Demonstration

Requirements:

- A disposable Kubernetes cluster.
- kubectl configured for that cluster.
- Permission to create namespaces and Deployments.
- Access to the NGINX container image repository.

Run the interactive demonstration script:

```bash
bash commands.sh
```

Alternatively, deploy the initial state manually:

```bash
kubectl apply -f deployment.yaml
```

The manifest and script are alternative ways to begin with
a clean namespace. Run the script before manually applying
the manifest, or remove the previous lab namespace first.

The script reconstructs the original exercise and includes
additional diagnostic and verification commands.

## Cleanup

After completing the exercise, remove the dedicated laboratory
namespace if its resources are no longer needed.

```bash
kubectl delete namespace demo01
```

## Limitations

This demonstration verified Kubernetes workload state through
kubectl. It did not measure application-level HTTP availability
or simulate production traffic.

The exact Kubernetes server version and failed image pull
event details were not recorded during the original exercise.

The accompanying script and manifest were prepared from the
recorded practical session and have not been independently
executed as a complete automated workflow.
## Technical Documentation

- [Technical Writeup (PDF)](demo01_technical_writeup.pdf)
- [LaTeX Source](demo01-technical-writeup.tex)
- [Deployment Manifest](deployment.yaml)
- [Demonstration Script](commands.sh)

## References

- [Kubernetes Deployments](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
- [Kubernetes ReplicaSets](https://kubernetes.io/docs/concepts/workloads/controllers/replicaset/)
- [Kubernetes Container Images](https://kubernetes.io/docs/concepts/containers/images/)
- [Kubernetes Services](https://kubernetes.io/docs/concepts/services-networking/service/)
