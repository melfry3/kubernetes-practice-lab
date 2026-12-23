set -u
. /opt/lab/private/common.sh
. /opt/lab/private/cka-cluster.sh
require_kubeadm_cluster || exit 1
cka_kubeadm_reset_both
rm -f "$HOME/.kube/config"
echo "Cluster reset. Initialize it with kubeadm, then join cka-w1."
