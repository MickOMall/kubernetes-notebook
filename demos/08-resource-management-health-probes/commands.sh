#!/usr/bin/env bash

set -euo pipefail
cd "$(dirname "$0")"

echo "Demo 08 - Resource Management and Health Probes"

kubectl create namespace demo08

echo "Challenge 1 - Resource baseline"

kubectl apply -f baseline-pod.yaml
kubectl wait -n demo08 --for=condition=Ready \
  pod/baseline-pod --timeout=120s

kubectl describe pod baseline-pod -n demo08
kubectl describe node

echo "Challenge 2 - Requests, limits and QoS"

kubectl apply -f burstable-pod.yaml
kubectl apply -f guaranteed-pod.yaml

kubectl wait -n demo08 --for=condition=Ready \
  pod/burstable-pod pod/guaranteed-pod --timeout=120s

kubectl get pods -n demo08 \
  -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass,STATUS:.status.phase

kubectl describe pod burstable-pod -n demo08
kubectl describe pod guaranteed-pod -n demo08
kubectl describe node

echo "Challenge 3 - Memory exhaustion"

kubectl apply -f oom-pod.yaml

kubectl wait -n demo08 \
  --for=jsonpath='{.status.phase}'=Failed \
  pod/oom-pod --timeout=180s

kubectl describe pod oom-pod -n demo08
kubectl logs oom-pod -n demo08

reason=$(kubectl get pod oom-pod -n demo08 \
  -o jsonpath='{.status.containerStatuses[0].state.terminated.reason}')

if [[ "$reason" != "OOMKilled" ]]; then
  echo "Unexpected termination reason: $reason"
  exit 1
fi

kubectl get pods -n demo08

echo "Challenge 4 - Resource governance"

kubectl delete pods --all -n demo08

kubectl apply -f resource-quota.yaml
kubectl apply -f limit-range.yaml

kubectl describe resourcequota -n demo08
kubectl describe limitrange -n demo08

kubectl apply -f baseline-pod.yaml
kubectl describe pod baseline-pod -n demo08

kubectl apply -f burstable-pod.yaml
kubectl apply -f guaranteed-pod.yaml

kubectl wait -n demo08 --for=condition=Ready \
  pod/baseline-pod pod/burstable-pod \
  pod/guaranteed-pod --timeout=120s

if output=$(kubectl run quota-test -n demo08 \
  --image=ubuntu:24.04 \
  --command -- sleep 3600 2>&1); then
  echo "Unexpected result: fourth Pod admitted"
  exit 1
else
  echo "$output"
  if ! grep -q "exceeded quota" <<< "$output"; then
    echo "Unexpected admission error"
    exit 1
  fi
fi

kubectl describe resourcequota -n demo08
kubectl delete pods --all -n demo08

echo "Challenge 5 - Readiness probes"

kubectl apply -f readiness-pod.yaml
kubectl apply -f readiness-service.yaml

kubectl wait -n demo08 \
  --for=jsonpath='{.status.phase}'=Running \
  pod/readiness-pod --timeout=120s

sleep 6

kubectl get pods -n demo08
kubectl describe pod readiness-pod -n demo08

kubectl get endpointslices -n demo08 \
  -l kubernetes.io/service-name=readiness-service \
  -o yaml

kubectl exec -n demo08 readiness-pod \
  -- touch /tmp/ready

kubectl wait -n demo08 --for=condition=Ready \
  pod/readiness-pod --timeout=60s

sleep 3

kubectl get pods -n demo08
kubectl get endpointslices -n demo08 \
  -l kubernetes.io/service-name=readiness-service \
  -o yaml

kubectl exec -n demo08 readiness-pod \
  -- rm /tmp/ready

kubectl wait -n demo08 --for=condition=Ready=false \
  pod/readiness-pod --timeout=60s

sleep 3

kubectl get pods -n demo08
kubectl get endpointslices -n demo08 \
  -l kubernetes.io/service-name=readiness-service \
  -o yaml

echo "Challenge 6 - Liveness and recovery"

kubectl apply -f liveness-pod.yaml

kubectl wait -n demo08 --for=condition=Ready \
  pod/liveness-pod --timeout=120s

sleep 6

kubectl describe pod liveness-pod -n demo08

kubectl exec -n demo08 liveness-pod \
  -- rm /tmp/healthy

recovered=false

for attempt in $(seq 1 40); do
  restarts=$(kubectl get pod liveness-pod -n demo08 \
    -o jsonpath='{.status.containerStatuses[0].restartCount}')

  if [[ "${restarts:-0}" -ge 1 ]]; then
    recovered=true
    break
  fi

  sleep 3
done

if [[ "$recovered" != "true" ]]; then
  echo "Container restart not observed"
  exit 1
fi

kubectl wait -n demo08 --for=condition=Ready \
  pod/liveness-pod --timeout=120s

kubectl describe pod liveness-pod -n demo08

kubectl exec -n demo08 liveness-pod \
  -- ls -l /tmp/healthy

kubectl get pods -n demo08
kubectl describe resourcequota -n demo08

echo "Demo 08 complete"

# Optional cleanup:
# kubectl delete namespace demo08
