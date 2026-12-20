set -u
mkdir -p /var/lib/lab-extra
touch /var/lib/lab-extra/blocker.log
# Occupy 8080 as the practice user so they can stop it.
if [ -n "${USER:-}" ] && [ "$USER" != root ]; then
  chown "$USER:$USER" /var/lib/lab-extra/blocker.log
  pid=$(sudo -u "$USER" bash -c 'node "$1" >>"$2" 2>&1 & echo $!' bash "$APP/blocker.js" /var/lib/lab-extra/blocker.log)
else
  node "$APP/blocker.js" >/var/lib/lab-extra/blocker.log 2>&1 &
  pid=$!
fi
echo "$pid" > /var/lib/lab-extra/blocker.pid
