#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")"

NAMESPACE="demo06"

kubectl create namespace "$NAMESPACE" \
  --dry-run=client -o yaml | kubectl apply -f -

inspect_pod() {
    local pod="$1"

    kubectl wait \
      --for=condition=Ready \
      "pod/$pod" \
      -n "$NAMESPACE" \
      --timeout=120s

    echo
    echo "===== $pod: Identity ====="

    kubectl exec -n "$NAMESPACE" "$pod" -- whoami
    kubectl exec -n "$NAMESPACE" "$pod" -- id

    echo "===== $pod: Kernel Security Attributes ====="

    kubectl exec -n "$NAMESPACE" "$pod" -- \
      sh -c 'grep -E "Cap|NoNewPrivs|Seccomp" /proc/$$/status'

    echo "===== $pod: Filesystem Verification ====="

    kubectl exec -n "$NAMESPACE" "$pod" -- sh -c '
        echo "Testing root filesystem:"
        touch /hardening-test || true
        ls -l /hardening-test || true

        echo "Testing temporary storage:"
        touch /tmp/hardening-test || true
        ls -l /tmp/hardening-test || true
    '
}

echo "===== Challenge 1: Baseline ====="

kubectl apply -f baseline-pod.yaml
inspect_pod baseline-pod

echo "===== Challenge 2: Non-Root Execution ====="

kubectl apply -f nonroot-pod.yaml
inspect_pod nonroot-pod

echo "===== Challenge 3: Privilege Escalation ====="

kubectl apply -f no-escalation-pod.yaml
inspect_pod no-escalation-pod

echo "===== Challenge 4: Linux Capabilities ====="

kubectl apply -f drop-capabilities-pod.yaml
inspect_pod drop-capabilities-pod

echo "===== Challenge 5: Read-Only Filesystem ====="

kubectl apply -f readonly-pod.yaml
inspect_pod readonly-pod

echo "===== Challenge 5: Controlled Writable Storage ====="

kubectl apply -f readonly-volume-pod.yaml
inspect_pod readonly-volume-pod

echo "===== Challenge 6: Seccomp ====="

kubectl apply -f hardened-pod.yaml
inspect_pod hardened-pod

echo "===== Final Pod Status ====="

kubectl get pods -n "$NAMESPACE" -o wide

echo "===== Experiment Complete ====="

echo "Cleanup: kubectl delete namespace $NAMESPACE"
