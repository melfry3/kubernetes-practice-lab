set -u
. /opt/lab/private/common.sh
require_k3s_cluster || exit 1
mkdir -p /mnt/cka-logs
echo static-pv-ok > /mnt/cka-logs/index.html
kubectl apply -f "$APP/k8s/logs-pv.yaml" >/dev/null
kubectl apply -f "$APP/k8s/logs-pvc.yaml" >/dev/null
kubectl apply -f "$APP/k8s/logs.yaml" >/dev/null
