# Demo 06 - Container Hardening

## Objective

Implement and verify multiple layers of Kubernetes container
hardening using Linux security mechanisms and Kubernetes
security contexts.

## Environment

- Kubernetes sandbox (Killercoda)
- Namespace: demo06
- Container image: ubuntu:24.04
- Linux security contexts
- kubectl

## Security Controls

- Non-root execution
- Privilege escalation prevention
- Linux capability removal
- Read-only root filesystem
- Controlled writable storage using emptyDir
- Seccomp syscall filtering

## Methodology

Seven Pods were deployed incrementally to isolate and
evaluate the effects of individual security controls.

Security attributes were inspected using:

```bash
whoami
id
grep -E 'Cap|NoNewPrivs|Seccomp' /proc/$$/status
```

Filesystem restrictions were evaluated by attempting
to create files in the root directory and /tmp.

## Experimental Results

| Pod | UID | CapEff | CapBnd | NoNewPrivs | Seccomp |
|---|---:|---:|---:|---:|---:|
| baseline-pod | 0 | 14 | 14 | 0 | 0 |
| nonroot-pod | 1000 | 0 | 14 | 0 | 0 |
| no-escalation-pod | 1000 | 0 | 14 | 1 | 0 |
| drop-capabilities-pod | 1000 | 0 | 0 | 1 | 0 |
| readonly-pod | 1000 | 0 | 0 | 1 | 0 |
| readonly-volume-pod | 1000* | 0* | 0* | 1* | 0* |
| hardened-pod | 1000 | 0 | 0 | 1 | 2 |

Capability values represent the number of enabled bits
in each capability set.

*Expected from the manifest; not independently inspected
in the readonly-volume-pod.

## Filesystem Verification

| Pod | Write to / | Write to /tmp |
|---|---|---|
| baseline-pod | Allowed | Not tested |
| nonroot-pod | Permission denied | Allowed |
| no-escalation-pod | Permission denied | Allowed |
| drop-capabilities-pod | Permission denied | Allowed |
| readonly-pod | Not tested | Read-only filesystem |
| readonly-volume-pod | Read-only filesystem | Allowed |
| hardened-pod | Read-only filesystem | Allowed |

## Final Hardened Container

The hardened container produced the following results:

```text
uid=1000(ubuntu) gid=1000(ubuntu)

CapInh: 0000000000000000
CapPrm: 0000000000000000
CapEff: 0000000000000000
CapBnd: 0000000000000000
CapAmb: 0000000000000000
NoNewPrivs: 1
Seccomp: 2
Seccomp_filters: 1
```

## Security Implications

Non-root execution reduces initial process privileges.
Privilege escalation prevention restricts privilege gains
through program execution.

Dropping Linux capabilities removes unnecessary privileged
operations. A read-only root filesystem protects application
files against modification, while an emptyDir volume provides
controlled writable storage.

Seccomp reduces the available kernel system call surface.

These controls collectively demonstrate defense in depth
and the principle of least privilege.

## Limitations

- Individual blocked system calls were not tested.
- Actual privilege escalation exploits were not attempted.
- Supplementary group membership remained inherited from
  the container image.
- Network isolation and Kubernetes API authorization
  require separate security controls.
- Runtime defaults may differ across environments.

## Reproduction

Apply the manifests and execute the verification commands
provided in commands.sh.

## Technical Documentation

- [Technical Write-up (PDF)](demo06_technical_writeup.pdf)
- [LaTeX Source](demo06-technical-writeup.tex)
- [Verification Commands](commands.sh)

## Author

Michael (Mick) O'Malley

December 2026
