if command -v systemctl >/dev/null 2>&1 && systemctl is-active lab-notes >/dev/null 2>&1; then
  pass "lab-notes.service is active"
else
  fail "lab-notes.service is not active (systemctl status lab-notes)"
fi
check_http_local http://127.0.0.1:3000 '"ok":true'
