ok=$(kubectl get job seed-job -o jsonpath='{.status.succeeded}' 2>/dev/null || true)
if [ "${ok:-0}" -ge 1 ] 2>/dev/null; then pass "Job seed-job succeeded"
else fail "Job seed-job has not succeeded (kubectl get job seed-job; kubectl logs job/seed-job)"; fi
