set -u
# build an OLD image from a temporary copy of the previous message
tmpdir=$(mktemp -d)
cp -a "$APP/." "$tmpdir/"
sed -i 's/version 2/version 1/' "$tmpdir/server.js"
docker build -q -t docker-rebuild:1.0 "$tmpdir" >/dev/null
rm -rf "$tmpdir"
docker rm -f docker-rebuild >/dev/null 2>&1 || true
docker run -d --name docker-rebuild -p 3000:3000 docker-rebuild:1.0 >/dev/null
