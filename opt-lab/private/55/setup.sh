set -u
. /opt/lab/private/common.sh
. /opt/lab/private/cka-cluster.sh
require_kubeadm_cluster || exit 1
cka_ensure_cluster || exit 1
command -v helm >/dev/null || { echo "helm is not installed"; exit 1; }
