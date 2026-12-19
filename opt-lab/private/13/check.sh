if sudo -u "$user" -H kubectl get nodes >/dev/null 2>&1; then pass "kubectl works as $user without sudo"; else fail "kubectl doesn't work as $user without sudo yet"; fi
check_deploy default status-api
check_http default status-api / '"ok":true'
