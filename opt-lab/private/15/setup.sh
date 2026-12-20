set -u
docker build -q -t docker-save:1.0 "$APP" >/dev/null
