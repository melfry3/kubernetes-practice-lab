set -u
. /opt/lab/private/common.sh
. /opt/lab/private/cka-cluster.sh
require_kubeadm_cluster || exit 1
cka_ensure_cluster || exit 1
kubectl create deploy upgrade-web --image=nginx:1.27-alpine --replicas=2 >/dev/null 2>&1 || true
kubectl rollout status deploy/upgrade-web --timeout=90s >/dev/null || true
ver=$(kubectl get node cka-cp -o jsonpath='{.status.nodeInfo.kubeletVersion}' 2>/dev/null || true)
echo "Current control-plane kubelet: $ver (upgrade to ${CKA_UPGRADE#v})"
