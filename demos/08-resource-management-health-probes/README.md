# Demo 08 — Resource Management and Health Probes

## Objective

Demonstrate Kubernetes resource management, namespace-level resource governance, application health monitoring, and automated container recovery.

## Environment

- Killercoda Kubernetes sandbox
- Kubernetes v1.37.1
- Ubuntu 24.04
- containerd v2.2.1
- Cilium CNI
- Namespace: `demo08`
- Node capacity: 1 vCPU and approximately 2.19 GiB of memory

## Demonstration Overview

| Challenge | Objective | Result |
|---|---|---|
| 1 | Establish resource baseline | BestEffort QoS verified |
| 2 | Configure requests and limits | Three QoS classes demonstrated |
| 3 | Simulate memory exhaustion | OOMKilled, exit code 137 |
| 4 | Enforce namespace resource policies | Defaulting and quota rejection verified |
| 5 | Configure readiness probes | Endpoint readiness changed without restarting |
| 6 | Configure liveness probes | Automated container recovery verified |

## Resource Requests and Limits

Three Pods were deployed with different resource configurations.

| Pod | CPU Request | CPU Limit | Memory Request | Memory Limit | QoS |
|---|---|---|---|---|---|
| baseline-pod | None | None | None | None | BestEffort |
| burstable-pod | 100m | 200m | 64Mi | 128Mi | Burstable |
| guaranteed-pod | 100m | 100m | 64Mi | 64Mi | Guaranteed |

The scheduler uses resource requests when determining workload placement. Resource limits constrain runtime consumption.

Configured CPU limits exceeded node capacity, demonstrating resource overcommitment.

## Memory Exhaustion

A Python container with a 64 MiB memory limit attempted to allocate 128 MiB.

Observed results:

- Pod phase: Failed
- Termination reason: OOMKilled
- Exit code: 137
- Restart count: 0
- Restart policy: Never

The experiment demonstrated container-level memory enforcement through a bounded allocation.

## ResourceQuota and LimitRange

ResourceQuota established aggregate namespace resource constraints. LimitRange supplied default resource settings and configured minimum and maximum container resource values.

Recreating the original baseline Pod resulted in automatic resource defaulting and a QoS classification change from BestEffort to Burstable.

Final namespace quota utilization:

| Resource | Used | Hard Limit |
|---|---|---|
| Pods | 3 | 3 |
| CPU requests | 300m | 400m |
| CPU limits | 500m | 800m |
| Memory requests | 192Mi | 256Mi |
| Memory limits | 320Mi | 512Mi |

A fourth Pod was rejected with a Forbidden error because the namespace Pod quota had been reached.

## Readiness Probes

An NGINX container used an executable readiness probe to check for `/tmp/ready`.

Creating and removing the file changed the Pod's readiness status without restarting the container.

The associated EndpointSlice reflected the readiness changes, demonstrating how Kubernetes manages endpoint eligibility for normal Service traffic.

## Liveness Probes

An Ubuntu container used an executable liveness probe to check for `/tmp/healthy`.

Removing the file caused two consecutive probe failures. The kubelet terminated and restarted the container.

Observed results:

- Restart count increased from 0 to 1.
- The container ID changed.
- The Pod retained its IP address.
- The health-check file was automatically recreated.
- The container returned to a healthy running state.

## Health Probe Comparison

| Probe | Purpose |
|---|---|
| Readiness | Determines eligibility for normal Service traffic |
| Liveness | Detects failures requiring container restart |
| Startup | Protects slow-starting applications from premature readiness and liveness checks |

Startup probes were covered conceptually rather than experimentally.

## Security Implications

Resource constraints help mitigate resource exhaustion and reduce the impact of malfunctioning or compromised workloads.

ResourceQuota and LimitRange provide namespace-level governance, while health probes support application availability and automated recovery.

These mechanisms contribute to defense in depth and protection of the availability component of the CIA triad.

## Reproduction

Run `bash commands.sh` in a disposable Kubernetes environment.

The script recreates the demonstration and performs resource and health-check inspections.

## Technical Documentation

- [Technical write-up (PDF)](demo08_technical_writeup.pdf)
- [LaTeX source](demo08-technical-writeup.tex)

## Author

Michael (Mick) O'Malley — December 2026
