# Demo 02 — Services, DNS and Networking

## Overview

This demonstration explores Kubernetes networking fundamentals through the implementation of ClusterIP and NodePort Services, DNS resolution, EndpointSlices, and internal application connectivity.

## Environment

- Killercoda Kubernetes Sandbox
- Two-node Kubernetes cluster
- Cilium CNI
- CoreDNS
- Nginx
- BusyBox

## 1. Namespace and Deployment

Create a dedicated namespace and deploy three nginx replicas.

```bash
kubectl create namespace demo-02
kubectl config set-context --current --namespace=demo-02
kubectl apply -f deployment.yaml
kubectl get pods -o wide
```

Each Pod receives an individual IP address. However, these addresses are ephemeral and may change when Pods are replaced.

## 2. ClusterIP Service

Create a ClusterIP Service to provide stable internal connectivity to the nginx Deployment.

```bash
kubectl apply -f service.yaml
kubectl get svc
kubectl describe svc web-service
```

Observed Service configuration:

| Property | Value |
|---|---|
| Service Name | web-service |
| ClusterIP | 10.101.12.232 |
| Port | 80 |
| Target Port | 80 |
| Selector | app=web |

The Service uses label selectors to identify its backend Pods.

## 3. EndpointSlices

```bash
kubectl get endpointslices
kubectl get pods -o wide
```

Observed backend endpoints:

- 192.168.1.51
- 192.168.0.183
- 192.168.1.134

The EndpointSlice contained the IP addresses of all three nginx Pods, demonstrating how Kubernetes tracks Service backends across multiple nodes.

## 4. Internal Connectivity

Create a temporary BusyBox client Pod.

```bash
kubectl run client --image=busybox:1.36 --restart=Never -- sleep 3600
kubectl exec -it client -- sh
```

Test connectivity using the Service IP.

```bash
wget -qO- http://10.101.12.232
```

The nginx welcome page was successfully returned.

## 5. DNS and Service Discovery

```bash
nslookup web-service
wget -qO- http://web-service
nslookup web-service.demo-02.svc.cluster.local
```

Observed DNS resolution:

```text
Server: 10.96.0.10
Name: web-service.demo-02.svc.cluster.local
Address: 10.101.12.232
```

CoreDNS successfully resolved the Service hostname to its ClusterIP. This allows applications to communicate without hardcoding individual Pod IP addresses.

## 6. Service Resilience

Delete an existing nginx Pod and inspect the replacement.

```bash
kubectl delete pod <pod-name>
kubectl get pods -o wide
kubectl get endpointslices
kubectl get svc
kubectl exec client -- wget -qO- http://web-service
```

The ReplicaSet controller maintains the desired replica count, while Kubernetes updates the Service endpoints as backend Pods change. The Service provides a stable address independently of individual Pod lifecycles.

## 7. NodePort Service

```bash
kubectl apply -f nodeport.yaml
kubectl get svc
kubectl get nodes -o wide
```

Observed configuration:

| Property | Value |
|---|---|
| Service Name | web-nodeport |
| ClusterIP | 10.102.235.28 |
| Service Port | 80 |
| NodePort | 30565 |

Test connectivity from the sandbox terminal.

```bash
curl http://172.30.1.2:30565
curl http://172.30.2.2:30565
```

NodePort connectivity was successfully established within the sandbox environment.

## 8. Security Considerations

- ClusterIP reduces external exposure but does not provide network isolation.
- NodePort increases the potential attack surface by exposing an application through node-level ports.
- Kubernetes permits Pod-to-Pod communication by default.
- NetworkPolicies can restrict ingress and egress traffic.
- DNS resolution does not provide authentication or authorization.
- Sensitive internal applications should use appropriate network segmentation, authentication, and encryption.

## Key Takeaways

- Services provide stable connectivity to ephemeral Pods.
- Label selectors determine Service backends.
- EndpointSlices track backend endpoints.
- CoreDNS provides internal service discovery.
- NodePort enables connectivity through node IP addresses and allocated ports.
- Network connectivity and network security are separate concepts.

## Cleanup

```bash
kubectl config set-context --current --namespace=default
kubectl delete namespace demo-02
```

## Status

Completed — implemented and tested in a live Kubernetes sandbox.
