set -u
. /opt/lab/private/common.sh
require_k3s_cluster || exit 1
kubectl apply -f "$APP/k8s/fast-local.yaml" >/dev/null
kubectl apply -f "$APP/k8s/app-data-pvc.yaml" >/dev/null
