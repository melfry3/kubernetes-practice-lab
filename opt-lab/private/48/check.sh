prov=$(kubectl get sc fast-local -o jsonpath='{.provisioner}' 2>/dev/null || true)
[ "$prov" = "rancher.io/local-path" ] && pass "StorageClass fast-local uses rancher.io/local-path" || fail "StorageClass fast-local provisioner is '$prov'"
bind=$(kubectl get sc fast-local -o jsonpath='{.volumeBindingMode}' 2>/dev/null || true)
[ "$bind" = WaitForFirstConsumer ] && pass "fast-local volumeBindingMode is WaitForFirstConsumer" || fail "fast-local volumeBindingMode is '$bind'"
def=$(kubectl get sc fast-local -o jsonpath='{.metadata.annotations.storageclass\.kubernetes\.io/is-default-class}' 2>/dev/null || true)
[ "$def" = true ] && pass "fast-local is the default StorageClass" || fail "fast-local is not annotated as the default StorageClass"
old=$(kubectl get sc local-path -o jsonpath='{.metadata.annotations.storageclass\.kubernetes\.io/is-default-class}' 2>/dev/null || true)
[ "$old" = true ] && fail "local-path is still marked default" || pass "local-path is not the default StorageClass"
phase=$(kubectl get pvc app-data -o jsonpath='{.status.phase}' 2>/dev/null || true)
[ "$phase" = Bound ] && pass "PVC app-data is Bound" || fail "PVC app-data is not Bound (phase='$phase')"
if kubectl get deploy app-data >/dev/null 2>&1; then
  wait_deploy_ready default app-data 60s && pass "Deployment app-data is Ready" || fail "Deployment app-data is not Ready"
  mnt=$(kubectl get deploy app-data -o jsonpath='{.spec.template.spec.containers[0].volumeMounts[*].mountPath}')
  echo "$mnt" | grep -qw /data && pass "app-data mounts /data" || fail "app-data does not mount /data"
elif kubectl get pod app-data >/dev/null 2>&1; then
  ready=$(kubectl get pod app-data -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')
  [ "$ready" = True ] && pass "Pod app-data is Ready" || fail "Pod app-data is not Ready"
  mnt=$(kubectl get pod app-data -o jsonpath='{.spec.containers[0].volumeMounts[*].mountPath}')
  echo "$mnt" | grep -qw /data && pass "app-data mounts /data" || fail "app-data does not mount /data"
else
  fail "No Deployment or Pod named app-data mounts the claim"
fi
