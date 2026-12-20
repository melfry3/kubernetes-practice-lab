check_deploy default audit-api
uid=$(kubectl exec deploy/audit-api -- id -u 2>/dev/null)
if [ -z "$uid" ]; then fail "couldn't run 'id -u' in the audit-api pod (is it running?)"
elif [ "$uid" != 0 ]; then pass "container runs as non-root (uid $uid)"
else fail "container runs as root (uid 0): keep USER node"; fi
check_http default audit-api / '"ok":true'
