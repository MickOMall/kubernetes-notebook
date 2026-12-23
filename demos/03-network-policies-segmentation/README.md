# Demo 03 — NetworkPolicies and Network Segmentation

## Overview

This demonstration explores Kubernetes network security through the implementation of default-deny ingress and egress policies, label-based access restrictions, DNS exceptions, and least-privilege network segmentation.

## Environment

- Killercoda Kubernetes Sandbox
- Two-node Kubernetes cluster
- Cilium CNI
- CoreDNS
- Nginx
- BusyBox

## 1. Environment Setup

```bash
kubectl create namespace demo-03
kubectl config set-context --current --namespace=demo-03

kubectl run backend --image=nginx --labels="app=backend"

kubectl run trusted --image=busybox:1.36 --labels="access=trusted" -- sleep 3600

kubectl run untrusted --image=busybox:1.36 --labels="access=untrusted" -- sleep 3600

kubectl expose pod backend --name=backend-service --port=80 --target-port=80

kubectl get pods --show-labels
kubectl get svc
```

Three Pods were created to simulate a backend application, an authorized client, and an unauthorized client.

## 2. Baseline Connectivity

```bash
kubectl exec trusted -- wget -T 5 -qO- http://backend-service

kubectl exec untrusted -- wget -T 5 -qO- http://backend-service
```

Both clients were initially able to communicate with the backend.

Kubernetes permits Pod-to-Pod communication by default. Labels and namespaces alone do not provide network isolation.

## 3. Default-Deny Ingress

```bash
kubectl apply -f default-deny-ingress.yaml
kubectl get netpol
kubectl describe netpol default-deny-ingress
```

The policy selects all Pods within the namespace and establishes ingress isolation without permitting any incoming connections.

Both trusted and untrusted clients were blocked from accessing the backend.

## 4. Selective Ingress Access

```bash
kubectl apply -f allow-trusted.yaml

kubectl exec trusted -- wget -T 5 -qO- http://backend-service

kubectl exec untrusted -- wget -T 5 -qO- http://backend-service
```

The trusted client successfully accessed the backend, while the untrusted client remained blocked.

Kubernetes NetworkPolicies are additive. Applicable policies collectively determine permitted traffic rather than following sequential firewall rule evaluation.

## 5. Label-Based Access Control Experiment

The untrusted Pod's label was temporarily modified to match the trusted ingress selector.

```bash
kubectl label pod untrusted access=trusted --overwrite

kubectl exec untrusted -- wget -T 5 -qO- http://backend-service
```

The previously untrusted Pod successfully accessed the backend.

The original label was then restored.

```bash
kubectl label pod untrusted access=untrusted --overwrite

kubectl exec untrusted -- wget -T 5 -qO- http://backend-service
```

Access was blocked again.

This experiment demonstrates the importance of restricting workload creation and label modifications through RBAC and admission controls.

## 6. Default-Deny Egress

```bash
kubectl apply -f default-deny-egress.yaml

kubectl exec trusted -- wget -T 5 -qO- http://backend-service

kubectl exec trusted -- nslookup backend-service
```

Default-deny egress restricts outbound connections, including DNS queries and application traffic.

When both source egress and destination ingress are restricted, both must permit the connection.

## 7. DNS Egress Exception

```bash
kubectl get pods -n kube-system -l k8s-app=kube-dns

kubectl apply -f allow-dns.yaml

kubectl exec trusted -- nslookup backend-service
```

DNS connectivity was restored by allowing traffic to CoreDNS Pods in the kube-system namespace on TCP and UDP port 53.

Backend HTTP connectivity remained restricted.

## 8. Selective Egress Access

```bash
kubectl apply -f allow-trusted-egress.yaml

kubectl exec trusted -- wget -T 5 -qO- http://backend-service

kubectl exec untrusted -- wget -T 5 -qO- http://backend-service
```

The trusted client regained backend connectivity while the untrusted client remained blocked.

## 9. Final Security Configuration

| Traffic | Result |
|---|---|
| Trusted to Backend TCP 80 | Allowed |
| Untrusted to Backend TCP 80 | Denied |
| Trusted to CoreDNS | Allowed |
| Untrusted to CoreDNS | Allowed |
| Other ordinary Pod egress | Denied by policy |

## 10. Security Considerations

- NetworkPolicies are additive rather than sequential.
- Cilium enforces NetworkPolicies through its networking data plane.
- Default-deny policies establish a foundation for least-privilege networking.
- Egress restrictions reduce opportunities for data exfiltration, lateral movement, and command-and-control communication.
- Label-based access controls depend on secure workload management.
- RBAC and admission controls help protect workload labels from unauthorized modification.
- DNS exceptions should be restricted to approved DNS infrastructure.
- NetworkPolicies provide traffic filtering, not encryption or application-level authentication.

## Limitations

This demonstration tested application connectivity within a single namespace and used a namespace selector to permit DNS traffic to kube-system.

Cross-namespace application isolation, encrypted traffic, and comprehensive exfiltration prevention were not independently tested.

## Cleanup

```bash
kubectl config set-context --current --namespace=default
kubectl delete namespace demo-03
```

## Status

Complete — implemented and tested in a live Kubernetes sandbox.
