export KUBECONFIG=/etc/kubernetes/admin.conf
if [ ! -f /etc/kubernetes/admin.conf ]; then fail "control plane is not initialized (/etc/kubernetes/admin.conf missing)"; else
  if sudo -u "$user" -H env KUBECONFIG="$home/.kube/config" kubectl get nodes >/dev/null 2>&1; then pass "kubectl works as $user without sudo"
  else fail "kubectl does not work as $user without sudo (copy admin.conf to ~/.kube/config)"; fi
  for n in cka-cp cka-w1; do
    st=$(kubectl get node "$n" --no-headers 2>/dev/null | awk '{print $2}')
    [ "$st" = Ready ] && pass "node $n is Ready" || fail "node $n is not Ready (status='$st')"
  done
  dns=$(kubectl -n kube-system get pods -l k8s-app=kube-dns --no-headers 2>/dev/null | awk '$3=="Running"{c++} END{print c+0}')
  [ "$dns" -ge 1 ] && pass "CoreDNS is Running" || fail "CoreDNS is not Running (install a CNI)"
fi
