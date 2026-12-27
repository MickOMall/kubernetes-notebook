#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")"

# Demo 07 - Pod Security Admission

# Namespace setup
kubectl create namespace demo07

# Challenge 1 - Privileged profile
kubectl label namespace demo07 \
  pod-security.kubernetes.io/enforce=privileged \
  --overwrite

kubectl apply -f privileged-pod.yaml

kubectl wait --for=condition=Ready \
  pod/privileged-pod -n demo07 --timeout=120s

kubectl exec -n demo07 privileged-pod -- sh -c \
  'whoami; id; grep -E "Cap|NoNewPrivs|Seccomp" /proc/$$/status'

# Challenge 2 - Baseline enforcement
kubectl label namespace demo07 \
  pod-security.kubernetes.io/enforce=baseline \
  --overwrite

kubectl get namespace demo07 --show-labels
kubectl get pods -n demo07

kubectl delete pod privileged-pod -n demo07

# Expected admission rejection
if kubectl apply -f privileged-pod.yaml; then
  echo "ERROR: Privileged Pod unexpectedly admitted"
  exit 1
fi

kubectl apply -f baseline-pod.yaml

kubectl wait --for=condition=Ready \
  pod/baseline-pod -n demo07 --timeout=120s

# Challenge 3 - Restricted enforcement
kubectl label namespace demo07 \
  pod-security.kubernetes.io/enforce=restricted \
  --overwrite

kubectl get namespace demo07 --show-labels
kubectl get pods -n demo07

kubectl delete pod baseline-pod -n demo07

# Expected admission rejection
if kubectl apply -f baseline-pod.yaml; then
  echo "ERROR: Baseline Pod unexpectedly admitted"
  exit 1
fi

# Challenge 4 - Restricted-compliant workload
kubectl apply -f restricted-pod.yaml

kubectl wait --for=condition=Ready \
  pod/restricted-pod -n demo07 --timeout=120s

kubectl exec -n demo07 restricted-pod -- sh -c \
  'whoami; id; grep -E "Cap|NoNewPrivs|Seccomp" /proc/$$/status'

# Expected permission denial
if kubectl exec -n demo07 restricted-pod -- \
  touch /hardening-test; then
  echo "ERROR: Unexpected root directory write"
  exit 1
fi

kubectl exec -n demo07 restricted-pod -- \
  touch /tmp/hardening-test

kubectl exec -n demo07 restricted-pod -- \
  ls -l /tmp/hardening-test

# Challenge 5 - Warning mode
kubectl label namespace demo07 \
  pod-security.kubernetes.io/enforce=baseline \
  pod-security.kubernetes.io/warn=restricted \
  --overwrite

kubectl get namespace demo07 --show-labels

# Expected warning with successful admission
kubectl apply -f baseline-pod.yaml

kubectl wait --for=condition=Ready \
  pod/baseline-pod -n demo07 --timeout=120s

# Enforcement remains active
if kubectl apply -f privileged-pod.yaml; then
  echo "ERROR: Privileged Pod unexpectedly admitted"
  exit 1
fi

kubectl get pods -n demo07

# Challenge 6 - Audit mode
kubectl label namespace demo07 \
  pod-security.kubernetes.io/enforce=baseline \
  pod-security.kubernetes.io/warn=privileged \
  pod-security.kubernetes.io/audit=restricted \
  --overwrite

kubectl get namespace demo07 --show-labels

kubectl delete pod baseline-pod -n demo07

kubectl apply -f baseline-pod.yaml

kubectl wait --for=condition=Ready \
  pod/baseline-pod -n demo07 --timeout=120s

# Inspect audit configuration when running on the control plane
API_MANIFEST="/etc/kubernetes/manifests/kube-apiserver.yaml"

if [ -r "$API_MANIFEST" ]; then
  grep -E 'audit-log-path|audit-policy-file|audit-webhook-config-file' \
    "$API_MANIFEST" || echo "No explicit audit flags found"
else
  echo "API server manifest unavailable"
fi

kubectl get pods -n demo07
kubectl get namespace demo07 --show-labels

# Optional cleanup
# kubectl delete namespace demo07
