set -u
mkdir -p /var/lib/lab-extra
# Occupy 8080 as the practice user so they can stop it.
if [ -n "${USER:-}" ] && [ "$USER" != root ]; then
  sudo -u "$USER" node "$APP/blocker.js" >/var/lib/lab-extra/blocker.log 2>&1 &
else
  node "$APP/blocker.js" >/var/lib/lab-extra/blocker.log 2>&1 &
fi
echo $! > /var/lib/lab-extra/blocker.pid
