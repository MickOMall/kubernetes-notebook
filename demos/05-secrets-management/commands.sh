
#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

NS="demo05"
SA="system:serviceaccount:demo05:secret-reader"

# Run only in a disposable Kubernetes lab.
# All credentials below are synthetic demonstration values.

echo "=== Challenge 1: Secret Creation ==="

kubectl create namespace "$NS" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f db-secret.yaml

kubectl get secrets -n "$NS"
kubectl describe secret db-secret -n "$NS"
kubectl get secret db-secret -n "$NS" -o yaml

echo "=== Challenge 2: Base64 Decoding ==="

kubectl get secret db-secret -n "$NS" \
  -o jsonpath='{.data.username}' | base64 -d
echo

kubectl get secret db-secret -n "$NS" \
  -o jsonpath='{.data.password}' | base64 -d
echo

echo "=== Challenge 3: Environment Variables ==="

kubectl apply -f secret-pod.yaml

kubectl wait --for=condition=Ready \
  pod/secret-pod -n "$NS" --timeout=120s

kubectl exec -n "$NS" secret-pod -- \
  printenv DB_USERNAME DB_PASSWORD

kubectl describe pod secret-pod -n "$NS"

echo "=== Challenge 4: Mounted Secret Volumes ==="

kubectl apply -f secret-volume-pod.yaml

kubectl wait --for=condition=Ready \
  pod/secret-volume-pod -n "$NS" --timeout=120s

kubectl exec -n "$NS" secret-volume-pod -- \
  ls /etc/db-secrets

kubectl exec -n "$NS" secret-volume-pod -- \
  cat /etc/db-secrets/username
echo

kubectl exec -n "$NS" secret-volume-pod -- \
  cat /etc/db-secrets/password
echo

kubectl describe pod secret-volume-pod -n "$NS"

echo "=== Challenge 5: Credential Rotation ==="

# Preserve the original manifest and apply a modified copy.

sed 's/demoPassword123/RotatedPassword456/' \
  db-secret.yaml | kubectl apply -f -

kubectl get secret db-secret -n "$NS" \
  -o jsonpath='{.data.password}' | base64 -d
echo

echo "Environment variable after rotation:"

kubectl exec -n "$NS" secret-pod -- \
  printenv DB_PASSWORD

echo "Waiting for mounted Secret propagation:"

UPDATED=false

for ((i=0; i<60; i++)); do
  VALUE=$(kubectl exec -n "$NS" secret-volume-pod -- \
    cat /etc/db-secrets/password)

  if [[ "$VALUE" == "RotatedPassword456" ]]; then
    echo "$VALUE"
    UPDATED=true
    break
  fi

  sleep 5
done

if [[ "$UPDATED" != "true" ]]; then
  echo "Secret propagation was not observed within 300 seconds."
  exit 1
fi

kubectl get pods -n "$NS"

echo "Recreating environment variable Pod:"

kubectl delete pod secret-pod -n "$NS"
kubectl apply -f secret-pod.yaml

kubectl wait --for=condition=Ready \
  pod/secret-pod -n "$NS" --timeout=120s

kubectl exec -n "$NS" secret-pod -- \
  printenv DB_USERNAME DB_PASSWORD

kubectl get pods -n "$NS"

echo "=== Challenge 6: RBAC Authorization ==="

kubectl apply -f serviceaccount.yaml

echo "Initial authorization check:"

kubectl auth can-i get secrets \
  --as="$SA" -n "$NS" || true

kubectl apply -f role.yaml
kubectl apply -f rolebinding.yaml

echo "Get Secrets:"
kubectl auth can-i get secrets \
  --as="$SA" -n "$NS"

echo "List Secrets:"
kubectl auth can-i list secrets \
  --as="$SA" -n "$NS" || true

echo "Delete Secrets:"
kubectl auth can-i delete secrets \
  --as="$SA" -n "$NS" || true

echo "Update Secrets:"
kubectl auth can-i update secrets \
  --as="$SA" -n "$NS" || true

echo "Get Pods:"
kubectl auth can-i get pods \
  --as="$SA" -n "$NS" || true

echo "Cross-namespace Secret access:"
kubectl auth can-i get secrets \
  --as="$SA" -n default || true

echo "Retrieving Secret as ServiceAccount:"

kubectl get secret db-secret -n "$NS" \
  --as="$SA" -o yaml

echo "Revoking access:"

kubectl delete rolebinding secret-read-binding -n "$NS"

kubectl auth can-i get secrets \
  --as="$SA" -n "$NS" || true

kubectl get secret db-secret \
  --as="$SA" -n "$NS" || true

echo "=== Demonstration Complete ==="

# Optional cleanup:
# kubectl delete namespace demo05
