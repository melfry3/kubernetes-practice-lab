# Helpers for the 2-node kubeadm CKA cluster. Sourced by scenarios 52-57.
CKA_CP_IP="${CKA_CP_IP:-192.168.77.20}"
CKA_W1_IP="${CKA_W1_IP:-192.168.77.21}"
CKA_POD_CIDR="${CKA_POD_CIDR:-10.244.0.0/16}"
CKA_BASE="$(cat /var/lib/lab/cka-k8s-base 2>/dev/null || echo v1.32)"
CKA_UPGRADE="$(cat /var/lib/lab/cka-k8s-upgrade 2>/dev/null || echo v1.33)"

cka_backup_control_plane() {
  mkdir -p /var/lib/lab/cka-backup
  [ -f /etc/kubernetes/manifests/kube-apiserver.yaml ] && cp -a /etc/kubernetes/manifests/kube-apiserver.yaml /var/lib/lab/cka-backup/kube-apiserver.yaml
  [ -f /etc/kubernetes/manifests/kube-scheduler.yaml ] && cp -a /etc/kubernetes/manifests/kube-scheduler.yaml /var/lib/lab/cka-backup/kube-scheduler.yaml
  [ -f /etc/kubernetes/manifests/etcd.yaml ] && cp -a /etc/kubernetes/manifests/etcd.yaml /var/lib/lab/cka-backup/etcd.yaml
}

cka_worker_ready_ssh() {
  cka_ssh_worker "true" >/dev/null 2>&1
}

cka_kubeadm_reset_both() {
  kubeadm reset -f >/dev/null 2>&1 || true
  rm -rf /etc/cni/net.d /var/lib/etcd /root/.kube /home/candidate/.kube/config
  if cka_worker_ready_ssh; then
    cka_ssh_worker "kubeadm reset -f >/dev/null 2>&1 || true; rm -rf /etc/cni/net.d /root/.kube" || true
  fi
}

cka_apply_cni() {
  kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml >/dev/null
}

cka_wait_nodes_ready() {
  local want="${1:-2}" i ready
  for i in $(seq 1 60); do
    ready=$(kubectl get nodes --no-headers 2>/dev/null | awk '$2=="Ready"{c++} END{print c+0}')
    [ "$ready" -ge "$want" ] && return 0
    sleep 3
  done
  return 1
}

cka_init_control_plane() {
  if [ -f /etc/kubernetes/admin.conf ] && kubectl --kubeconfig=/etc/kubernetes/admin.conf get nodes >/dev/null 2>&1; then
    export KUBECONFIG=/etc/kubernetes/admin.conf
    return 0
  fi
  kubeadm init --apiserver-advertise-address="$CKA_CP_IP" --pod-network-cidr="$CKA_POD_CIDR" --node-name=cka-cp >/tmp/cka-kubeadm-init.log
  export KUBECONFIG=/etc/kubernetes/admin.conf
  mkdir -p /root/.kube
  cp -a /etc/kubernetes/admin.conf /root/.kube/config
  cka_apply_cni
}

cka_join_worker() {
  cka_worker_ready_ssh || { echo "  (setup) cannot SSH to worker $(cka_worker_host) as root"; return 1; }
  if kubectl get node cka-w1 >/dev/null 2>&1; then
    return 0
  fi
  local join
  join=$(kubeadm token create --print-join-command)
  cka_ssh_worker "$join --node-name=cka-w1" >/dev/null
}

cka_ensure_cluster() {
  require_kubeadm_cluster || return 1
  cka_init_control_plane
  cka_join_worker || true
  cka_wait_nodes_ready 1 || { echo "  (setup) control plane did not become Ready"; return 1; }
  cka_backup_control_plane
  if [ -n "${user:-}" ] && [ "$user" != root ]; then
    home=$(getent passwd "$user" | cut -d: -f6)
    install -d -m 700 -o "$user" -g "$user" "$home/.kube"
    install -m 600 -o "$user" -g "$user" /etc/kubernetes/admin.conf "$home/.kube/config"
  fi
}

cka_switch_apt_minor() { # v1.33
  local ver="$1"
  install -d -m 755 /etc/apt/keyrings
  curl -fsSL "https://pkgs.k8s.io/core:/stable:/${ver}/deb/Release.key" | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
  echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${ver}/deb/ /" > /etc/apt/sources.list.d/kubernetes.list
}
