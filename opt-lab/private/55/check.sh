export KUBECONFIG=/etc/kubernetes/admin.conf
if helm status web >/dev/null 2>&1; then pass "Helm release web is installed"
else fail "Helm release web is not installed"; fi
rep=$(kubectl get deploy web -o jsonpath='{.spec.replicas}' 2>/dev/null || true)
[ "$rep" = 2 ] && pass "Deployment web replicas is 2" || fail "Deployment web replicas is '$rep' (want 2)"
img=$(kubectl get deploy web -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null || true)
echo "$img" | grep -q 'nginx:1.27-alpine' && pass "web image is nginx:1.27-alpine" || fail "web image is '$img'"
wait_deploy_ready default web 60s && pass "Deployment web is Ready" || fail "Deployment web is not Ready"
env=$(kubectl get cm prod-overlay-env -o jsonpath='{.data.env}' 2>/dev/null || true)
[ "$env" = prod ] && pass "Kustomize prod overlay ConfigMap prod-overlay-env has env=prod" || fail "ConfigMap prod-overlay-env with env=prod not found (got '$env')"
est=$(kubectl get crd widgets.cka.lab -o jsonpath='{.status.conditions[?(@.type=="Established")].status}' 2>/dev/null || true)
[ "$est" = True ] && pass "CRD widgets.cka.lab is Established" || fail "CRD widgets.cka.lab is not Established"
size=$(kubectl get widget sample -o jsonpath='{.spec.size}' 2>/dev/null || true)
[ "$size" = 3 ] && pass "Widget sample has spec.size=3" || fail "Widget sample is missing or size is '$size'"
