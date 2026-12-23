set -u
. /opt/lab/private/common.sh
. /opt/lab/private/cka-cluster.sh
require_kubeadm_cluster || exit 1
cka_ensure_cluster || exit 1
cka_backup_control_plane
kubectl create configmap restore-me --from-literal=token=cka-etcd-ok >/dev/null
rm -f /opt/etcd-backup.db
rm -rf /var/lib/etcd-restore
