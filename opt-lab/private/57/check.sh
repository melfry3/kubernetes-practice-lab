export KUBECONFIG=/etc/kubernetes/admin.conf
if kubectl get nodes >/dev/null 2>&1; then pass "kubectl can reach the API server"
else fail "kubectl still cannot reach the API server"; fi
st=$(kubectl get node cka-cp --no-headers 2>/dev/null | awk '{print $2}')
[ "$st" = Ready ] && pass "node cka-cp is Ready" || fail "node cka-cp is not Ready (status='$st')"
if grep -q -- '--tls-cert-file=/etc/kubernetes/pki/apiserver.crt$' /etc/kubernetes/manifests/kube-apiserver.yaml; then
  pass "kube-apiserver tls-cert-file points at apiserver.crt"
else
  fail "kube-apiserver.yaml still has a bad tls-cert-file"
fi
