if ! kubectl get crd gateways.gateway.networking.k8s.io >/dev/null 2>&1; then
  fail "Gateway API CRDs are not installed"; 
fi
if kubectl -n edge get gateway lab-gw >/dev/null 2>&1; then pass "Gateway edge/lab-gw exists"
else fail "Gateway edge/lab-gw not found"; fi
if kubectl -n edge get httproute lab-route >/dev/null 2>&1; then pass "HTTPRoute edge/lab-route exists"
else fail "HTTPRoute edge/lab-route not found"; fi

class=$(kubectl -n edge get gateway lab-gw -o jsonpath='{.spec.gatewayClassName}' 2>/dev/null || true)
[ "$class" = traefik ] && pass "lab-gw uses GatewayClass traefik" || fail "lab-gw gatewayClassName is '$class' (want traefik)"
lport=$(kubectl -n edge get gateway lab-gw -o jsonpath='{.spec.listeners[0].port}' 2>/dev/null || true)
[ "$lport" = 8000 ] && pass "lab-gw HTTP listener port is 8000" || fail "lab-gw listener port is '$lport' (want 8000, Traefik web entryPoint)"

# wait for the route to be accepted
for i in $(seq 1 20); do
  acc=$(kubectl -n edge get httproute lab-route -o jsonpath='{.status.parents[0].conditions[?(@.type=="Accepted")].status}' 2>/dev/null || true)
  [ "$acc" = True ] && break
  sleep 2
done

gw_addr=$(kubectl -n edge get gateway lab-gw -o jsonpath='{.status.addresses[0].value}' 2>/dev/null || true)
tip=$(kubectl -n kube-system get svc traefik -o jsonpath='{.spec.clusterIP}' 2>/dev/null || true)
nodeip=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}' 2>/dev/null || true)

curl_path() {
  local path=$1 want=$2 body="" url
  for url in "http://${gw_addr}${path}" "http://${tip}${path}" "http://127.0.0.1${path}" "http://${nodeip}${path}"; do
    case "$url" in
      http:///|http:///*) continue ;;
    esac
    body=$(curl -sS -m 4 "$url" 2>/dev/null || true)
    echo "$body" | grep -q "$want" && { echo "$body"; return 0; }
  done
  echo "$body"
  return 1
}

if curl_path /blue blue >/dev/null; then pass "GET /blue returned blue"
else fail "GET /blue did not return blue through the Gateway"; fi
if curl_path /green green >/dev/null; then pass "GET /green returned green"
else fail "GET /green did not return green through the Gateway"; fi

seen_blue=0; seen_green=0
for i in $(seq 1 24); do
  body=""
  for url in "http://${tip}/split" "http://${gw_addr}/split" "http://${nodeip}/split"; do
    case "$url" in
      http:///split|http:/// ) continue ;;
    esac
    body=$(curl -sS -m 4 "$url" 2>/dev/null || true)
    [ -n "$body" ] && break
  done
  echo "$body" | grep -q blue && seen_blue=1
  echo "$body" | grep -q green && seen_green=1
done
if [ "$seen_blue" = 1 ] && [ "$seen_green" = 1 ]; then pass "GET /split returned both blue and green"
else fail "GET /split did not show both backends (blue=$seen_blue green=$seen_green)"; fi
