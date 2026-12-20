set -u
docker build -q -t docker-tag:build "$APP" >/dev/null
