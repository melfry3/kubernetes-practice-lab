img=$(kubectl get deploy checkout -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null || true)
if [ "$img" = "nginx:1.27-alpine" ]; then pass "checkout is running the last good image nginx:1.27-alpine"
else fail "checkout image is '$img' (roll back the bad revision)"; fi
wait_deploy_ready default checkout 60s && pass "Deployment checkout is Ready" || fail "Deployment checkout is not Ready"

if ! kubectl get hpa checkout >/dev/null 2>&1; then fail "HPA checkout not found"
else
  target=$(kubectl get hpa checkout -o jsonpath='{.spec.scaleTargetRef.name}')
  min=$(kubectl get hpa checkout -o jsonpath='{.spec.minReplicas}')
  max=$(kubectl get hpa checkout -o jsonpath='{.spec.maxReplicas}')
  cpu=$(kubectl get hpa checkout -o jsonpath='{.spec.metrics[0].resource.target.averageUtilization}')
  [ "$target" = checkout ] && pass "HPA targets Deployment checkout" || fail "HPA scaleTargetRef is '$target'"
  [ "$min" = 1 ] && pass "HPA minReplicas is 1" || fail "HPA minReplicas is '$min' (want 1)"
  [ "$max" = 4 ] && pass "HPA maxReplicas is 4" || fail "HPA maxReplicas is '$max' (want 4)"
  [ "$cpu" = 50 ] && pass "HPA CPU target is 50%" || fail "HPA CPU averageUtilization is '$cpu' (want 50)"
fi
