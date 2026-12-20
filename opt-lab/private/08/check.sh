if curl -s -m 3 http://127.0.0.1:8080 | grep -q blocked; then
  fail "port 8080 is still served by the blocker process"
fi
check_http_local http://127.0.0.1:8080 '"ok":true'
