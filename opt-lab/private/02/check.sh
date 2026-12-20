f=$(find "$home/app" -name service.conf | head -1)
if [ -z "$f" ]; then fail "service.conf not found under ~/app"
elif grep -q '^MODE=ready$' "$f"; then pass "service.conf has MODE=ready"
else fail "service.conf does not have MODE=ready yet (got: $(grep MODE= "$f" || true))"; fi
