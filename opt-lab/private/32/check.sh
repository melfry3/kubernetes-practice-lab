# kubectl here is K3s's kubectl. Outside a login shell KUBECONFIG is unset, and it
# then reads root-only /etc/rancher/k3s/k3s.yaml. The candidate's login shell sets
# KUBECONFIG=$HOME/.kube/config, so test that file as the candidate.
if sudo -u "$user" -H env KUBECONFIG="$home/.kube/config" kubectl get nodes >/dev/null 2>&1; then pass "kubectl works as $user without sudo"; else fail "kubectl doesn't work as $user without sudo yet"; fi
check_deploy default status-api
check_http default status-api / '"ok":true'
