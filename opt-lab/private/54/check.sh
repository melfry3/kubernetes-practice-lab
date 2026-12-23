export KUBECONFIG=/etc/kubernetes/admin.conf
if [ -f /opt/etcd-backup.db ]; then
  if ETCDCTL_API=3 etcdctl snapshot status /opt/etcd-backup.db >/dev/null 2>&1; then pass "snapshot /opt/etcd-backup.db is valid"
  else fail "/opt/etcd-backup.db exists but is not a valid etcd snapshot"; fi
else fail "snapshot /opt/etcd-backup.db is missing"; fi
host=$(grep -A2 'name: etcd-data' /etc/kubernetes/manifests/etcd.yaml 2>/dev/null | grep path: | awk '{print $2}' | head -1)
# also accept the common hostPath form
if grep -q '/var/lib/etcd-restore' /etc/kubernetes/manifests/etcd.yaml 2>/dev/null; then pass "etcd manifest points at /var/lib/etcd-restore"
else fail "etcd.yaml does not use data dir /var/lib/etcd-restore (current host path hint: '$host')"; fi
if kubectl get cm restore-me >/dev/null 2>&1; then
  tok=$(kubectl get cm restore-me -o jsonpath='{.data.token}' 2>/dev/null || true)
  [ "$tok" = cka-etcd-ok ] && pass "ConfigMap restore-me was recovered" || fail "ConfigMap restore-me exists but token is '$tok'"
else fail "ConfigMap restore-me is missing after restore"; fi
