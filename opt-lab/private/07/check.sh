if pgrep -f '[l]ab-hog' >/dev/null 2>&1 || pgrep -x lab-hog >/dev/null 2>&1; then
  fail "lab-hog is still running (ps aux | grep lab-hog)"
else
  pass "lab-hog is not running"
fi
