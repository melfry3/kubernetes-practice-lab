np=$(kubectl -n shop get networkpolicy --no-headers 2>/dev/null | wc -l)
[ "$np" -ge 1 ] && pass "shop has NetworkPolicy objects" || fail "shop has no NetworkPolicy"

try() { # ns target
  kubectl -n "$1" exec "$2" -- curl -sS -m 4 -o /dev/null -w '%{http_code}' http://api.shop.svc 2>/dev/null || echo fail
}

goodpod=$(kubectl -n clients get pod -l app=good -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)
badpod=$(kubectl -n clients get pod -l app=bad -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)
code=$(try clients "$goodpod")
[ "$code" = 200 ] && pass "allowed path: clients/good reached api.shop.svc" || fail "allowed path failed: clients/good -> api.shop.svc (got '$code')"
code=$(try clients "$badpod")
[ "$code" = 200 ] && fail "blocked path open: clients/bad reached api.shop.svc" || pass "blocked path: clients/bad cannot reach api.shop.svc"
code=$(kubectl exec netpol-probe -- curl -sS -m 4 -o /dev/null -w '%{http_code}' http://api.shop.svc 2>/dev/null || echo fail)
[ "$code" = 200 ] && fail "blocked path open: default/netpol-probe reached api.shop.svc" || pass "blocked path: default namespace cannot reach api.shop.svc"
