set -u
. /opt/lab/private/common.sh
require_k3s_cluster || exit 1
ensure_gateway_api || { echo "  (setup) Gateway API CRDs are not available"; exit 1; }
kubectl apply -f "$APP/k8s/edge.yaml" >/dev/null
kubectl -n edge rollout status deploy/echo-blue --timeout=90s >/dev/null
kubectl -n edge rollout status deploy/echo-green --timeout=90s >/dev/null
