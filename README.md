# Kubernetes Fundamentals & Security

A continuously evolving technical notebook documenting my study of Kubernetes, container internals, and cloud-native security.

## Topics Covered

### Kubernetes Fundamentals
- Cluster architecture and control plane components
- Pods, ReplicaSets, and Deployments
- Services, Ingress, CoreDNS, and CNI
- ConfigMaps, Secrets, and persistent storage
- Deployment strategies and rollbacks
- Resource requests, limits, and health probes

### Kubernetes Security
- Linux namespaces and cgroups
- Container runtimes and sandboxing
- NetworkPolicies
- RBAC and ServiceAccounts
- API security and admission control
- Secrets management and encryption
- SecurityContext and Linux capabilities
- Seccomp, AppArmor, and SELinux
- Pod Security Standards and Admission

## Technical Notebook

- [Full Technical Notebook (PDF)](Kubernetes_Notebook_Plain.pdf)
- [LaTeX Source](Kubernetes_Notebook_Plain.tex)

## Practical Demonstrations
| Demo | Topic | Status |
|---|---|---|
| 01 | [Deployments, Scaling, and Rollbacks](demos/01-deployments-scaling-rollbacks) | Complete |
| 02 | [Services, DNS, and Networking](demos/02-services-networking) | Complete |
| 03 | [NetworkPolicies and Network Segmentation](demos/03-network-policies-segmentation) | Complete |
| 04 | [RBAC and ServiceAccounts](demos/04-rbac-serviceaccounts) | Complete |
| 05 | [Secrets Management](demos/05-secrets-management) | Complete |
| 06 | [Container Hardening](demos/06-container-hardening) | Complete |
| 07 | [Pod Security Admission](demos/07-pod-security-admission) | Complete |
| 08 | [Resource Management and Health Probes](demos/08-resource-management-health-probes) | Complete |

## Project Status

**Complete — 8/8 practical demonstrations completed.**

This project provides a comprehensive, hands-on introduction to Kubernetes orchestration, networking, security, resource management, and workload resilience.

Each demonstration includes Kubernetes manifests, reproducible commands, experimental observations, and a technical write-up.

All eight demonstrations have been practically executed in a Kubernetes sandbox environment.

Future development may include advanced Kubernetes security, runtime threat detection, supply chain security, and production-grade cluster hardening.
## Author

Michael (Mick) O'Malley  
Computer Science | Muhlenberg College
