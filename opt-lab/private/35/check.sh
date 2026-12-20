check_deploy default notes-api
phase=$(kubectl get pvc notes-data -o jsonpath='{.status.phase}' 2>/dev/null || true)
[ "$phase" = Bound ] && pass "PVC notes-data is Bound" || fail "PVC notes-data is not Bound (phase='$phase')"
mnt=$(kubectl get deploy notes-api -o jsonpath='{.spec.template.spec.containers[0].volumeMounts[*].mountPath}' 2>/dev/null || true)
echo "$mnt" | grep -qw /data && pass "Deployment mounts /data" || fail "Deployment does not mount /data"
check_http default notes-api / 'hello-from-pvc'
