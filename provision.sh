#!/usr/bin/env bash
# Provision the Kubernetes practice VM. Run as root: sudo bash /tmp/lab-bundle/provision.sh
set -euo pipefail
B=/tmp/lab-bundle
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq docker.io nodejs npm curl jq git vim nano bash-completion >/dev/null
systemctl enable --now docker
# Docker sets the iptables FORWARD policy to DROP, which can cut K3s pod-to-pod traffic. Keep it ACCEPT (lab VM only).
cat > /etc/systemd/system/lab-forward-accept.service <<'EOF'
[Unit]
Description=Lab: keep iptables FORWARD policy ACCEPT for K3s pod networking
After=docker.service
Wants=docker.service
[Service]
Type=oneshot
ExecStart=/bin/sh -c 'iptables -P FORWARD ACCEPT; command -v iptables-legacy >/dev/null && iptables-legacy -P FORWARD ACCEPT || true'
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload; systemctl enable --now lab-forward-accept.service
if ! command -v k3s >/dev/null; then
  curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="server --write-kubeconfig-mode 600" sh -
fi
for i in $(seq 1 60); do k3s kubectl get nodes 2>/dev/null | grep -q ' Ready' && break; sleep 3; done
# Gateway API CRDs ship with current K3s. Enable Traefik's Gateway provider so
# scenario 51 can create Gateway and HTTPRoute objects. Older K3s builds get the
# standard CRDs applied if they are missing.
mkdir -p /var/lib/rancher/k3s/server/manifests
cat > /var/lib/rancher/k3s/server/manifests/k3s-traefik-config.yaml <<'EOF'
apiVersion: helm.cattle.io/v1
kind: HelmChartConfig
metadata:
  name: traefik
  namespace: kube-system
spec:
  valuesContent: |-
    providers:
      kubernetesIngress:
        enabled: true
      kubernetesGateway:
        enabled: true
    gateway:
      enabled: true
      listeners:
        web:
          namespacePolicy:
            from: All
EOF
k3s kubectl apply -f /var/lib/rancher/k3s/server/manifests/k3s-traefik-config.yaml >/dev/null || true
if ! k3s kubectl get crd gateways.gateway.networking.k8s.io >/dev/null 2>&1; then
  k3s kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.1/standard-install.yaml >/dev/null || true
fi
for i in $(seq 1 40); do k3s kubectl get crd gateways.gateway.networking.k8s.io >/dev/null 2>&1 && break; sleep 3; done
id candidate >/dev/null 2>&1 || useradd -m -s /bin/bash -G docker candidate
usermod -aG docker candidate
passwd -l candidate >/dev/null
install -d -m 700 -o candidate -g candidate /home/candidate/.ssh
install -m 600 -o candidate -g candidate "$B/lab_key.pub" /home/candidate/.ssh/authorized_keys
echo 'candidate ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/91-candidate; chmod 440 /etc/sudoers.d/91-candidate
install -d -m 700 -o candidate -g candidate /home/candidate/.kube
install -m 600 -o candidate -g candidate /etc/rancher/k3s/k3s.yaml /home/candidate/.kube/config
grep -q 'kubectl completion' /home/candidate/.bashrc || echo 'source <(kubectl completion bash)' >> /home/candidate/.bashrc
# k3s kubectl reads /etc/rancher/k3s/k3s.yaml, which is root-only (mode 600).
# Point the practice user at the copy in ~/.kube/config.
kube_line='export KUBECONFIG=$HOME/.kube/config'
for f in /home/candidate/.bashrc /home/candidate/.profile; do
  grep -qxF "$kube_line" "$f" || echo "$kube_line" >> "$f"
done
printf '%s\n' "$kube_line" > /etc/profile.d/lab-kubeconfig.sh
chmod 644 /etc/profile.d/lab-kubeconfig.sh
cat > /etc/ssh/sshd_config.d/50-lab.conf <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
PubkeyAuthentication yes
EOF
systemctl reload ssh || systemctl reload sshd || true
rm -rf /opt/lab && cp -a "$B/opt-lab" /opt/lab && chown -R root:root /opt/lab
chmod 755 /opt/lab /opt/lab/bin /opt/lab/scenarios /opt/lab/bin/lab
chmod 700 /opt/lab/private /opt/lab/solutions /opt/lab/private/lab-root
# scp from Windows does not keep the executable bit. Setup still runs via bash,
# and this restores +x so the scripts match the repo.
chmod 700 /opt/lab/private/*/setup.sh 2>/dev/null || true
chmod 700 /opt/lab/private/*/check.sh 2>/dev/null || true
chmod 700 /opt/lab/private/*/fixup.sh 2>/dev/null || true
chmod 700 /opt/lab/private/common.sh 2>/dev/null || true
chmod 700 /opt/lab/private/cka-cluster.sh 2>/dev/null || true
ln -sf /opt/lab/bin/lab /usr/local/bin/lab
# /opt/lab/bin/lab cannot cd the candidate's shell. Load a function named lab
# that calls the real command, then returns to ~ after start, next, and reset.
chmod 755 /opt/lab/shell
chmod 644 /opt/lab/shell/lab.sh
cat > /etc/profile.d/lab-shell.sh <<'EOF'
# Login shells: define the lab function for the practice user.
if [ -n "${BASH_VERSION-}" ] && [ -r /opt/lab/shell/lab.sh ]; then
  . /opt/lab/shell/lab.sh
fi
EOF
chmod 644 /etc/profile.d/lab-shell.sh
lab_fn_line='[ -r /opt/lab/shell/lab.sh ] && . /opt/lab/shell/lab.sh'
for f in /home/candidate/.bashrc /home/candidate/.profile; do
  grep -qxF "$lab_fn_line" "$f" || echo "$lab_fn_line" >> "$f"
done
chown candidate:candidate /home/candidate/.bashrc /home/candidate/.profile
install -d -m 755 /var/lib/lab
docker pull -q node:20-alpine >/dev/null
cat > /etc/motd <<'EOF'

  Kubernetes practice lab  (K3s single node + Docker)
  ---------------------------------------------------
  lab list          see the scenarios
  lab start 1       begin scenario 1 (wipes the cluster first)
  lab next          random round-robin of the scenarios
  lab next cka      CKA gap-sprint scenarios
  lab hint 1 1      first hint      |   lab check 1   am I done?
  lab reset         clean slate

EOF
chmod -x /etc/update-motd.d/* 2>/dev/null || true
echo PROVISION_DONE
k3s --version | head -1; docker --version; node --version
