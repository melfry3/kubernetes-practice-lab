export KUBECONFIG=/etc/kubernetes/admin.conf
st=$(kubectl get node cka-w1 --no-headers 2>/dev/null | awk '{print $2}')
[ "$st" = Ready ] && pass "node cka-w1 is Ready" || fail "node cka-w1 is not Ready (status='$st')"
if cka_ssh_worker "systemctl is-active kubelet" 2>/dev/null | grep -qx active; then pass "kubelet is active on cka-w1"
else fail "kubelet is not active on cka-w1"; fi
if cka_ssh_worker "systemctl is-active containerd" 2>/dev/null | grep -qx active; then pass "containerd is active on cka-w1"
else fail "containerd is not active on cka-w1"; fi
