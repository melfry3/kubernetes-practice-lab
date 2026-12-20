if sudo -u "$user" -H bash -lc 'command -v lab-hello >/dev/null && lab-hello' 2>/dev/null | grep -qx hello-from-path; then
  pass "lab-hello is on PATH and prints hello-from-path"
else
  fail "lab-hello is not available on PATH in a login shell"
fi
