node=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
taint=$(kubectl get node "$node" -o jsonpath='{.spec.taints}' 2>/dev/null || true)
echo "$taint" | grep -q cka-lab && pass "Node still has the cka-lab taint (do not remove it)" || fail "Node taint cka-lab is missing; the task is to tolerate it, not delete it"
disk=$(kubectl get node "$node" -o jsonpath='{.metadata.labels.disk}' 2>/dev/null || true)
[ "$disk" = ssd ] && pass "Node still labeled disk=ssd" || fail "Node label disk=ssd is missing"

if ! kubectl get deploy web >/dev/null 2>&1; then fail "Deployment web not found"; else
  wait_deploy_ready default web 60s && pass "Deployment web is Ready" || fail "Deployment web is not Ready (still Pending?)"
fi
podnode=$(kubectl get pods -l app=web -o jsonpath='{.items[0].spec.nodeName}' 2>/dev/null || true)
[ "$podnode" = "$node" ] && pass "web pod is scheduled on $node" || fail "web pod is not scheduled on $node (node='$podnode')"
tol=$(kubectl get deploy web -o json 2>/dev/null | jq -r '.spec.template.spec.tolerations[]? | select(.key=="cka-lab") | .effect')
echo "$tol" | grep -q NoSchedule && pass "web tolerates cka-lab:NoSchedule" || fail "web is missing a matching NoSchedule toleration for cka-lab"
aff=$(kubectl get deploy web -o json 2>/dev/null | jq -r '.spec.template.spec.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[]?.matchExpressions[]? | select(.key=="disk") | .values[]?' )
echo "$aff" | grep -qx ssd && pass "web requires node affinity disk=ssd" || fail "web is missing required node affinity for disk=ssd"
