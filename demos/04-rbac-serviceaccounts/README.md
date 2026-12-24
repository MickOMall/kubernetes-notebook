
# Demo 04 — RBAC and ServiceAccounts

## Overview

This demonstration explores Kubernetes API security through Role-Based Access Control (RBAC), ServiceAccounts, namespace-scoped authorization, credential management, and privilege revocation.

The objective is to implement and verify least-privilege access to the Kubernetes API.

## Environment

- Killercoda Kubernetes Sandbox
- Two-node Kubernetes cluster
- Kubernetes RBAC
- Nginx
- curl container image

## 1. Environment Setup

```bash
kubectl create namespace demo04
kubectl config set-context --current --namespace=demo04

kubectl create deployment web --image=nginx --replicas=2

kubectl create sa pod-reader

kubectl get pods
kubectl get sa
```

A dedicated namespace, application deployment, and ServiceAccount were created.

## 2. Baseline Authorization

```bash
kubectl auth can-i list pods --as=system:serviceaccount:demo04:pod-reader -n demo04

kubectl auth can-i delete pods --as=system:serviceaccount:demo04:pod-reader -n demo04
```

The ServiceAccount initially lacked permission to read or modify Pods.

## 3. Role Creation

```bash
kubectl apply -f pod-reader-role.yaml

kubectl get roles
kubectl describe role pod-reader
```

The Role defines read-only Pod permissions through the get, list, and watch verbs.

Creating a Role does not independently grant permissions to an identity.

## 4. RoleBinding Creation

```bash
kubectl apply -f pod-reader-binding.yaml

kubectl get rolebindings
```

The RoleBinding grants the pod-reader ServiceAccount the permissions defined by the Role within demo04.

## 5. Authorization Verification

```bash
kubectl auth can-i list pods --as=system:serviceaccount:demo04:pod-reader -n demo04

kubectl auth can-i get pods --as=system:serviceaccount:demo04:pod-reader -n demo04

kubectl auth can-i watch pods --as=system:serviceaccount:demo04:pod-reader -n demo04

kubectl auth can-i delete pods --as=system:serviceaccount:demo04:pod-reader -n demo04

kubectl auth can-i patch pods --as=system:serviceaccount:demo04:pod-reader -n demo04

kubectl auth can-i create pods --as=system:serviceaccount:demo04:pod-reader -n demo04

kubectl auth can-i get secrets --as=system:serviceaccount:demo04:pod-reader -n demo04
```

| Operation | Result |
|---|---|
| Get Pods | Allowed |
| List Pods | Allowed |
| Watch Pods | Allowed |
| Delete Pods | Denied |
| Patch Pods | Denied |
| Create Pods | Denied |
| Read Secrets | Denied |

## 6. Actual API Operations

```bash
kubectl get pods --as=system:serviceaccount:demo04:pod-reader -n demo04

kubectl get secrets --as=system:serviceaccount:demo04:pod-reader -n demo04

kubectl label pod --all access=trusted --overwrite --as=system:serviceaccount:demo04:pod-reader -n demo04
```

The read-only configuration permits Pod retrieval while preventing Secret retrieval and unauthorized label modifications.

This demonstrates how RBAC can complement the label-based NetworkPolicies implemented in Demo 03.

## 7. Namespace Isolation

```bash
kubectl auth can-i list pods --as=system:serviceaccount:demo04:pod-reader -n default

kubectl auth can-i list pods --as=system:serviceaccount:demo04:pod-reader -n kube-system

kubectl auth can-i list pods --as=system:serviceaccount:demo04:pod-reader --all-namespaces
```

The namespace-scoped RoleBinding does not grant permissions outside demo04.

## 8. ServiceAccount Authentication

```bash
kubectl apply -f api-client.yaml

kubectl exec -it api-client -n demo04 -- sh
```

Inside the container:

```bash
ls -l /var/run/secrets/kubernetes.io/serviceaccount/

TOKEN=$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)

CA=/var/run/secrets/kubernetes.io/serviceaccount/ca.crt

API=https://kubernetes.default.svc
```

Authorized API request:

```bash
curl --cacert "$CA" \
  -H "Authorization: Bearer $TOKEN" \
  "$API/api/v1/namespaces/demo04/pods"
```

Unauthorized API request:

```bash
curl --cacert "$CA" \
  -H "Authorization: Bearer $TOKEN" \
  "$API/api/v1/namespaces/demo04/secrets"
```

The Pod successfully authenticated using its mounted ServiceAccount token.

Pod retrieval succeeded, while Secret retrieval returned HTTP 403 Forbidden.

The CA certificate was used to verify the API server's TLS certificate.

Actual authentication tokens are intentionally excluded from this repository.

## 9. ServiceAccount Token Hardening

```bash
exit

kubectl apply -f api-client-hardened.yaml

kubectl exec -it api-client-hardened -n demo04 -- sh

ls -l /var/run/secrets/kubernetes.io/serviceaccount/
```

The hardened Pod disables automatic ServiceAccount token mounting.

```yaml
automountServiceAccountToken: false
```

This reduces credential exposure without modifying the underlying RBAC permissions.

## 10. Cluster-Wide Authorization

```bash
exit

kubectl apply -f cluster-pod-reader.yaml

kubectl apply -f cluster-pod-reader-binding.yaml

kubectl get pods -A --as=system:serviceaccount:demo04:pod-reader
```

A ClusterRole and ClusterRoleBinding were introduced to demonstrate how read-only permissions can be expanded across namespaces.

```bash
kubectl auth can-i list pods --as=system:serviceaccount:demo04:pod-reader --all-namespaces

kubectl auth can-i delete pods --as=system:serviceaccount:demo04:pod-reader -n kube-system

kubectl auth can-i get secrets --as=system:serviceaccount:demo04:pod-reader -n kube-system
```

The expanded configuration permits cluster-wide Pod visibility without granting Pod modification or Secret access.

## 11. Privilege Revocation

```bash
kubectl delete clusterrolebinding cluster-pod-reader-binding

kubectl auth can-i list pods --as=system:serviceaccount:demo04:pod-reader -n demo04

kubectl auth can-i list pods --as=system:serviceaccount:demo04:pod-reader --all-namespaces
```

Removing the ClusterRoleBinding revokes its cluster-wide permission grants while preserving the original namespace-scoped RoleBinding.

```bash
kubectl delete rolebinding pod-reader-binding -n demo04

kubectl auth can-i list pods --as=system:serviceaccount:demo04:pod-reader -n demo04
```

Removing the original RoleBinding revokes the remaining Pod read permissions, assuming no additional grants exist.

Restore the least-privilege configuration:

```bash
kubectl apply -f pod-reader-binding.yaml

kubectl delete clusterrole cluster-pod-reader
```

## 12. Authorization Summary

| Operation | Initial | RoleBinding | ClusterRoleBinding | Cluster Grant Revoked |
|---|---|---|---|---|
| Read Pods in demo04 | No | Yes | Yes | Yes |
| Read Pods in kube-system | No | No | Yes | No |
| List Pods cluster-wide | No | No | Yes | No |
| Modify Pods | No | No | No | No |
| Read Secrets | No | No | No | No |

## Security Considerations

- Authentication establishes identity.
- Authorization determines permitted API operations.
- RBAC permissions are additive and allow-only.
- Roles define namespace-scoped permissions.
- RoleBindings can reference Roles or ClusterRoles.
- ClusterRoleBindings grant permissions cluster-wide.
- Unnecessary ServiceAccount token mounting increases credential exposure.
- TLS certificate verification protects API communications.
- Read-only permissions can still expose sensitive infrastructure information.
- Removing a binding revokes its permission grants, not authentication credentials.
- RBAC and NetworkPolicies provide complementary security controls.

## Limitations

This demonstration focuses on Kubernetes API authorization and ServiceAccount credential exposure.

Token expiration, token audience restrictions, admission policies, external identity providers, and audit logging were not independently tested.

The authorization matrix describes the expected behavior of the demonstrated configuration, assuming no additional RBAC grants.

## Cleanup

```bash
kubectl delete clusterrolebinding cluster-pod-reader-binding --ignore-not-found

kubectl delete clusterrole cluster-pod-reader --ignore-not-found

kubectl config set-context --current --namespace=default

kubectl delete namespace demo04
```

## Status

Complete — practical RBAC and ServiceAccount security demonstration.
