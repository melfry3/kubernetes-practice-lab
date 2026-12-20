check_image docker-tag:1.0
cid=$(docker run -d -p 13015:3000 docker-tag:1.0 2>/dev/null || true)
sleep 2
if [ -n "$cid" ]; then
  check_http_local http://127.0.0.1:13015 '"ok":true'
  docker rm -f "$cid" >/dev/null 2>&1 || true
else
  fail "could not run docker-tag:1.0"
fi
