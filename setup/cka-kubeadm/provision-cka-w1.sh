#!/usr/bin/env bash
# Provision the CKA worker VM. Run as root: sudo bash /tmp/cka-bundle/provision-cka-w1.sh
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

install -d -m 700 /root/.ssh
if [ -f "$B/cka_cp.pub" ]; then
  grep -qxF "$(cat "$B/cka_cp.pub")" /root/.ssh/authorized_keys 2>/dev/null || cat "$B/cka_cp.pub" >> /root/.ssh/authorized_keys
  chmod 600 /root/.ssh/authorized_keys
fi

cat > /etc/ssh/sshd_config.d/50-lab.conf <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
PubkeyAuthentication yes
EOF
systemctl reload ssh || systemctl reload sshd || true
echo CKA_WORKER_PROVISION_DONE
