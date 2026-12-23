as="system:serviceaccount:team-a:deploy-bot"
if kubectl -n team-a get sa deploy-bot >/dev/null 2>&1; then pass "ServiceAccount team-a/deploy-bot exists"
else fail "ServiceAccount team-a/deploy-bot is missing"; fi

can() { kubectl auth can-i "$1" "$2" --as="$as" ${3:+-n "$3"} 2>/dev/null | grep -qx yes; }

for v in get list watch; do
  if can "$v" pods team-a; then pass "deploy-bot can $v pods in team-a"
  else fail "deploy-bot cannot $v pods in team-a"; fi
done
if can delete pods team-a; then fail "deploy-bot can delete pods in team-a (too much privilege)"
else pass "deploy-bot cannot delete pods in team-a"; fi
if can get secrets team-a; then fail "deploy-bot can get secrets in team-a (too much privilege)"
else pass "deploy-bot cannot get secrets in team-a"; fi
if can list pods default; then fail "deploy-bot can list pods in default (Role should be namespaced to team-a)"
else pass "deploy-bot cannot list pods in default"; fi
if can get nodes; then pass "deploy-bot can get nodes"
else fail "deploy-bot cannot get nodes"; fi
if can list nodes; then pass "deploy-bot can list nodes"
else fail "deploy-bot cannot list nodes"; fi
if can create nodes; then fail "deploy-bot can create nodes (too much privilege)"
else pass "deploy-bot cannot create nodes"; fi
