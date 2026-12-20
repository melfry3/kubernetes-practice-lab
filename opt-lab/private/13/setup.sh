set -u
docker build -q -t docker-run:1.0 "$APP" >/dev/null
# running, but no published port
docker rm -f docker-run >/dev/null 2>&1 || true
docker run -d --name docker-run docker-run:1.0 >/dev/null
