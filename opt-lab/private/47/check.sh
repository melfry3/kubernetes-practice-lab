phase=$(kubectl get pvc logs-pvc -o jsonpath='{.status.phase}' 2>/dev/null || true)
vol=$(kubectl get pvc logs-pvc -o jsonpath='{.spec.volumeName}' 2>/dev/null || true)
[ "$phase" = Bound ] && pass "PVC logs-pvc is Bound" || fail "PVC logs-pvc is not Bound (phase='$phase')"
[ "$vol" = logs-pv ] && pass "PVC logs-pvc is bound to logs-pv" || fail "PVC logs-pvc volume is '$vol' (want logs-pv)"
rp=$(kubectl get pv logs-pv -o jsonpath='{.spec.persistentVolumeReclaimPolicy}' 2>/dev/null || true)
[ "$rp" = Retain ] && pass "PV logs-pv reclaim policy is Retain" || fail "PV logs-pv reclaim policy is '$rp' (want Retain)"
mode=$(kubectl get pv logs-pv -o jsonpath='{.spec.accessModes[0]}' 2>/dev/null || true)
[ "$mode" = ReadWriteOnce ] && pass "PV logs-pv is ReadWriteOnce" || fail "PV logs-pv access mode is '$mode'"
mnt=$(kubectl get deploy logs -o jsonpath='{.spec.template.spec.containers[0].volumeMounts[*].mountPath}' 2>/dev/null || true)
echo "$mnt" | grep -qw /usr/share/nginx/html && pass "logs Deployment mounts the claim at /usr/share/nginx/html" || fail "logs Deployment does not mount /usr/share/nginx/html"
wait_deploy_ready default logs 60s && pass "Deployment logs is Ready" || fail "Deployment logs is not Ready"
pod=$(kubectl get pods -l app=logs -o json | jq -r '[.items[] | select(.metadata.deletionTimestamp == null) | select(any(.status.conditions[]?; .type=="Ready" and .status=="True"))][0].metadata.name // empty')
if [ -n "$pod" ]; then
  body=$(kubectl exec "$pod" -- cat /usr/share/nginx/html/index.html 2>/dev/null || true)
  echo "$body" | grep -q static-pv-ok && pass "pod reads index.html from the static volume" || fail "pod did not read static-pv-ok from the mounted volume"
fi
