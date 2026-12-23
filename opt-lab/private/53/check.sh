export KUBECONFIG=/etc/kubernetes/admin.conf
want=v1.33
for n in cka-cp cka-w1; do
  st=$(kubectl get node "$n" --no-headers 2>/dev/null | awk '{print $2}')
  ver=$(kubectl get node "$n" -o jsonpath='{.status.nodeInfo.kubeletVersion}' 2>/dev/null || true)
  [ "$st" = Ready ] && pass "node $n is Ready" || fail "node $n is not Ready (status='$st')"
  echo "$ver" | grep -q '^v1.33' && pass "node $n kubelet is $ver" || fail "node $n kubelet is '$ver' (want v1.33.x)"
done
ready=$(kubectl get deploy upgrade-web -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo 0)
[ "${ready:-0}" -ge 1 ] && pass "upgrade-web still has Ready replicas" || fail "upgrade-web has no Ready replicas"
