
#!/usr/bin/env bash

set -euo pipefail

NS="demo01"
DEPLOYMENT="web"
CONTAINER="nginx"

INITIAL_IMAGE="nginx:1.27"
UPDATED_IMAGE="nginx:1.28"
INVALID_IMAGE="nginx:1000"

pause() {
    echo
    read -r -p "Press Enter to continue..."
}

section() {
    echo
    echo "================================================"
    echo "$1"
    echo "================================================"
}

wait_for_rollout() {
    kubectl rollout status \
        deployment/"$DEPLOYMENT" \
        -n "$NS" \
        --timeout=180s
}

show_state() {
    kubectl get deployment -n "$NS"
    kubectl get replicasets -n "$NS"
    kubectl get pods -n "$NS"
}

section "Kubernetes Deployment Demonstration"

echo "Current Kubernetes context:"
kubectl config current-context

echo
echo "Use only a disposable Kubernetes lab environment."
echo "The demonstration intentionally introduces a failed image."

read -r -p "Type yes to continue: " CONFIRM

if [[ "$CONFIRM" != "yes" ]]; then
    echo "Demonstration cancelled."
    exit 0
fi

EXISTING_NAMESPACE=$(kubectl get namespace "$NS" \
    --ignore-not-found -o name)

if [[ -n "$EXISTING_NAMESPACE" ]]; then
    echo "Namespace $NS already exists."
    echo "Use a clean lab environment before continuing."
    exit 1
fi

section "Challenge 1: Namespace and Deployment Creation"

kubectl create namespace "$NS"

kubectl create deployment "$DEPLOYMENT" \
    --image="$INITIAL_IMAGE" \
    -n "$NS"

wait_for_rollout

kubectl get namespaces
show_state

kubectl scale deployment/"$DEPLOYMENT" \
    --replicas=3 \
    -n "$NS"

wait_for_rollout
show_state

pause

section "Challenge 2: Automated Pod Recovery"

POD=$(kubectl get pods \
    -n "$NS" \
    -l app="$DEPLOYMENT" \
    -o jsonpath='{.items[0].metadata.name}')

echo "Deleting Pod: $POD"

kubectl delete pod "$POD" -n "$NS"

wait_for_rollout

echo "Cluster state after Pod replacement:"
show_state

pause

section "Challenge 3: Horizontal Scaling"

echo "Scaling to five replicas."

kubectl scale deployment/"$DEPLOYMENT" \
    --replicas=5 \
    -n "$NS"

wait_for_rollout
show_state

pause

echo "Scaling down to two replicas."

kubectl scale deployment/"$DEPLOYMENT" \
    --replicas=2 \
    -n "$NS"

wait_for_rollout
show_state

pause

section "Challenge 4: Rolling Update"

kubectl set image deployment/"$DEPLOYMENT" \
    "$CONTAINER=$UPDATED_IMAGE" \
    -n "$NS"

wait_for_rollout

show_state

kubectl describe deployment "$DEPLOYMENT" \
    -n "$NS"

kubectl rollout history \
    deployment/"$DEPLOYMENT" \
    -n "$NS"

pause

section "Challenge 5: Intentional Deployment Failure"

kubectl set image deployment/"$DEPLOYMENT" \
    "$CONTAINER=$INVALID_IMAGE" \
    -n "$NS"

echo "Waiting for an image pull failure."

FAILED_POD=""

for ((i=0; i<30; i++)); do

    while IFS=$'\t' read -r NAME IMAGE REASON; do
        if [[ "$IMAGE" == "$INVALID_IMAGE" ]] &&
           [[ "$REASON" == "ErrImagePull" ||
              "$REASON" == "ImagePullBackOff" ]]; then

            FAILED_POD="$NAME"
            break
        fi
    done < <(
        kubectl get pods \
            -n "$NS" \
            -l app="$DEPLOYMENT" \
            -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.containers[0].image}{"\t"}{.status.containerStatuses[0].state.waiting.reason}{"\n"}{end}'
    )

    if [[ -n "$FAILED_POD" ]]; then
        break
    fi

    sleep 3

done

show_state

if [[ -n "$FAILED_POD" ]]; then
    echo "Detected failed Pod: $FAILED_POD"

    kubectl describe pod "$FAILED_POD" \
        -n "$NS"
else
    echo "Expected image pull failure was not confirmed."
    echo "Inspect the following cluster state."
fi

kubectl get events \
    -n "$NS" \
    --sort-by=.metadata.creationTimestamp

kubectl describe deployment "$DEPLOYMENT" \
    -n "$NS"

pause

section "Challenge 6: Rollback Recovery"

kubectl rollout undo \
    deployment/"$DEPLOYMENT" \
    -n "$NS"

wait_for_rollout

show_state

kubectl rollout history \
    deployment/"$DEPLOYMENT" \
    -n "$NS"

kubectl describe deployment "$DEPLOYMENT" \
    -n "$NS"

ACTUAL_IMAGE=$(kubectl get deployment "$DEPLOYMENT" \
    -n "$NS" \
    -o jsonpath='{.spec.template.spec.containers[0].image}')

if [[ "$ACTUAL_IMAGE" != "$UPDATED_IMAGE" ]]; then
    echo "ERROR: Deployment has an unexpected image."
    echo "Expected: $UPDATED_IMAGE"
    echo "Actual:   $ACTUAL_IMAGE"
    exit 1
fi

section "Demonstration Complete"

echo "Verified restored image: $ACTUAL_IMAGE"
echo
echo "Final Deployment state:"

kubectl get deployment "$DEPLOYMENT" -n "$NS"

echo
echo "Resources have been retained for further inspection."
echo "To remove the laboratory namespace, run:"
echo
echo "kubectl delete namespace $NS"
