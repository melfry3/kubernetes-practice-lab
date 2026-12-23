set -u
. /opt/lab/private/common.sh
require_k3s_cluster || exit 1
kubectl apply -f "$APP/k8s/checkout.yaml" >/dev/null
kubectl rollout status deploy/checkout --timeout=180s >/dev/null
kubectl set image deploy/checkout checkout=nginx:cka-broken-rollout >/dev/null
# leave the bad revision in place for the candidate to diagnose
sleep 2
