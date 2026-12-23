set -u
. /opt/lab/private/common.sh
. /opt/lab/private/cka-cluster.sh
require_kubeadm_cluster || exit 1
cka_ensure_cluster || exit 1
cka_worker_ready_ssh || { echo "cannot SSH to worker"; exit 1; }
mkdir -p /var/lib/lab/cka-backup
cka_ssh_worker "cat /etc/systemd/system/kubelet.service.d/10-kubeadm.conf" > /var/lib/lab/cka-backup/worker-kubelet-dropin
cka_ssh_worker "sed -i 's|/var/lib/kubelet/config.yaml|/var/lib/kubelet/config.yaml.broken|' /etc/systemd/system/kubelet.service.d/10-kubeadm.conf; systemctl daemon-reload; systemctl restart kubelet || true"
sleep 5
