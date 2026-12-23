np=$(kubectl -n secure get networkpolicy --no-headers 2>/dev/null | wc -l)
[ "$np" -ge 1 ] && pass "secure has NetworkPolicy objects" || fail "secure has no NetworkPolicy"
worker=$(kubectl -n secure get pod -l app=worker -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)
[ -n "$worker" ] || { fail "worker pod not found"; exit 0; }

code=$(kubectl -n secure exec "$worker" -- curl -sS -m 4 -o /dev/null -w '%{http_code}' http://backend.secure.svc.cluster.local 2>/dev/null || echo fail)
[ "$code" = 200 ] && pass "worker resolved and reached backend by DNS name" || fail "worker cannot reach backend by DNS (got '$code'); check egress DNS and backend rules"
code=$(kubectl -n secure exec "$worker" -- curl -sS -m 4 -o /dev/null -w '%{http_code}' http://other.secure.svc.cluster.local 2>/dev/null || echo fail)
[ "$code" = 200 ] && fail "worker can still reach other; egress should allow only backend plus DNS" || pass "worker cannot reach other"
