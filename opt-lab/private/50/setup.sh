set -u
. /opt/lab/private/common.sh
require_k3s_cluster || exit 1
kubectl apply -f "$APP/k8s/secure.yaml" >/dev/null
kubectl -n secure rollout status deploy/backend --timeout=90s >/dev/null
kubectl -n secure rollout status deploy/other --timeout=90s >/dev/null
kubectl -n secure rollout status deploy/worker --timeout=90s >/dev/null
