check_image docker-build:1.0
# prove the image actually runs the app
cid=$(docker run -d -p 13013:3000 docker-build:1.0 2>/dev/null || true)
sleep 2
if [ -n "$cid" ]; then
  check_http_local http://127.0.0.1:13013 '"ok":true'
  docker rm -f "$cid" >/dev/null 2>&1 || true
else
  fail "could not run docker-build:1.0"
fi
