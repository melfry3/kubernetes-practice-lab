set -u
docker build -q -t docker-logs:1.0 "$APP" >/dev/null
docker rm -f docker-logs >/dev/null 2>&1 || true
docker run -d --name docker-logs -p 3000:3000 docker-logs:1.0 >/dev/null || true
