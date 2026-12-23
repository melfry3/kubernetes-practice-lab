set -u
. /opt/lab/private/common.sh
. /opt/lab/private/cka-cluster.sh
require_kubeadm_cluster || exit 1
cka_ensure_cluster || exit 1
cka_backup_control_plane
# plant a bad apiserver cert path
sed -i 's|--tls-cert-file=/etc/kubernetes/pki/apiserver.crt|--tls-cert-file=/etc/kubernetes/pki/apiserver.crt.missing|' /etc/kubernetes/manifests/kube-apiserver.yaml
sleep 8
