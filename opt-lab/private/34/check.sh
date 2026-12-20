check_deploy default shop-api
check_http default shop-api / '"ok":true'

host=$(kubectl get ingress shop-api -o jsonpath='{.spec.rules[0].host}' 2>/dev/null || true)
svc=$(kubectl get ingress shop-api -o jsonpath='{.spec.rules[0].http.paths[0].backend.service.name}' 2>/dev/null || true)
port=$(kubectl get ingress shop-api -o jsonpath='{.spec.rules[0].http.paths[0].backend.service.port.number}' 2>/dev/null || true)
if [ "$host" = "shop.k8s-lab.local" ] && [ "$svc" = "shop-api" ] && [ "$port" = "80" ]; then
  pass "Ingress shop-api routes host shop.k8s-lab.local to Service shop-api:80"
else
  fail "Ingress shop-api is missing or does not route shop.k8s-lab.local to shop-api:80 (host='$host' service='$svc' port='$port')"
fi

# Prefer a live request through Traefik when the data path works.
body=""
tip=$(kubectl -n kube-system get svc traefik -o jsonpath='{.spec.clusterIP}' 2>/dev/null || true)
np=$(kubectl -n kube-system get svc traefik -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null || true)
for url in "http://${tip}/" "http://127.0.0.1/" "http://127.0.0.1:${np}/"; do
  [ -z "$tip" ] && [ "$url" = "http:///" ] && continue
  body=$(curl -s -m 5 -H "Host: shop.k8s-lab.local" "$url" || true)
  echo "$body" | grep -q '"ok":true' && break
done
if echo "$body" | grep -q '"ok":true'; then
  pass "Ingress Host shop.k8s-lab.local returned ok"
fi
