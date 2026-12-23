#!/usr/bin/env bash
# Provision the CKA control-plane VM and install the lab engine.
# Run as root: sudo bash /tmp/cka-bundle/provision-cka-cp.sh
# /tmp/cka-bundle must contain opt-lab/, lab_key.pub, versions.env, install-runtime.sh, provision-cka-cp.sh
set -euo pipefail
B=/tmp/cka-bundle
. "$B/versions.env"
bash "$B/install-runtime.sh" "$CKA_K8S_BASE"

id candidate >/dev/null 2>&1 || useradd -m -s /bin/bash candidate
passwd -l candidate >/dev/null
install -d -m 700 -o candidate -g candidate /home/candidate/.ssh
install -m 600 -o candidate -g candidate "$B/lab_key.pub" /home/candidate/.ssh/authorized_keys
echo 'candidate ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/91-candidate
chmod 440 /etc/sudoers.d/91-candidate

# Cluster key so lab setup on the control plane can repair the worker.
install -d -m 700 /var/lib/lab /root/.ssh
if [ ! -f /var/lib/lab/cka_id ]; then
  ssh-keygen -t ed25519 -f /var/lib/lab/cka_id -N "" -C cka-cp-lab >/dev/null
fi
chmod 600 /var/lib/lab/cka_id
install -m 600 /var/lib/lab/cka_id /root/.ssh/id_ed25519
install -m 644 /var/lib/lab/cka_id.pub /root/.ssh/id_ed25519.pub
echo "$CKA_W1_IP" > /var/lib/lab/cka-worker
echo "$CKA_K8S_BASE" > /var/lib/lab/cka-k8s-base
echo "$CKA_K8S_UPGRADE" > /var/lib/lab/cka-k8s-upgrade

# Helm
if ! command -v helm >/dev/null 2>&1; then
  curl -fsSL https://get.helm.sh/helm-v3.16.4-linux-amd64.tar.gz | tar -xz -C /tmp
  install -m 755 /tmp/linux-amd64/helm /usr/local/bin/helm
  rm -rf /tmp/linux-amd64
fi

# etcdctl for snapshot labs
if ! command -v etcdctl >/dev/null 2>&1; then
  curl -fsSL -o /tmp/etcd.tgz https://github.com/etcd-io/etcd/releases/download/v3.5.16/etcd-v3.5.16-linux-amd64.tar.gz
  tar -xz -C /tmp -f /tmp/etcd.tgz
  install -m 755 /tmp/etcd-v3.5.16-linux-amd64/etcdctl /usr/local/bin/etcdctl
  rm -rf /tmp/etcd.tgz /tmp/etcd-v3.5.16-linux-amd64
fi

rm -rf /opt/lab && cp -a "$B/opt-lab" /opt/lab && chown -R root:root /opt/lab
chmod 755 /opt/lab /opt/lab/bin /opt/lab/scenarios /opt/lab/bin/lab
chmod 700 /opt/lab/private /opt/lab/solutions /opt/lab/private/lab-root
chmod 700 /opt/lab/private/*/setup.sh 2>/dev/null || true
chmod 700 /opt/lab/private/*/check.sh 2>/dev/null || true
chmod 700 /opt/lab/private/common.sh 2>/dev/null || true
ln -sf /opt/lab/bin/lab /usr/local/bin/lab
chmod 755 /opt/lab/shell
chmod 644 /opt/lab/shell/lab.sh
lab_fn_line='[ -r /opt/lab/shell/lab.sh ] && . /opt/lab/shell/lab.sh'
kube_line='export KUBECONFIG=$HOME/.kube/config'
for f in /home/candidate/.bashrc /home/candidate/.profile; do
  grep -qxF "$kube_line" "$f" || echo "$kube_line" >> "$f"
  grep -qxF "$lab_fn_line" "$f" || echo "$lab_fn_line" >> "$f"
done
chown candidate:candidate /home/candidate/.bashrc /home/candidate/.profile
printf '%s\n' "$kube_line" > /etc/profile.d/lab-kubeconfig.sh
chmod 644 /etc/profile.d/lab-kubeconfig.sh
cat > /etc/profile.d/lab-shell.sh <<'EOF'
if [ -n "${BASH_VERSION-}" ] && [ -r /opt/lab/shell/lab.sh ]; then
  . /opt/lab/shell/lab.sh
fi
EOF
chmod 644 /etc/profile.d/lab-shell.sh

grep -q 'kubectl completion' /home/candidate/.bashrc || echo 'source <(kubectl completion bash)' >> /home/candidate/.bashrc

cat > /etc/ssh/sshd_config.d/50-lab.conf <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
PubkeyAuthentication yes
EOF
systemctl reload ssh || systemctl reload sshd || true

cat > /etc/motd <<'EOF'

  CKA kubeadm lab  (cka-cp control plane)
  --------------------------------------
  lab list          see the scenarios
  lab start 52      bootstrap exercise (Days 5-8: 52-57)
  lab next cka      CKA gap-sprint scenarios
  lab hint 52 1     first hint      |   lab check 52
  lab reset         clean slate

EOF
chmod -x /etc/update-motd.d/* 2>/dev/null || true

echo
echo "Copy this control-plane public key to the worker trust file, then re-run worker provision if needed:"
echo "  /var/lib/lab/cka_id.pub"
cat /var/lib/lab/cka_id.pub
echo CKA_CP_PROVISION_DONE
