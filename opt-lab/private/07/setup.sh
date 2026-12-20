set -u
mkdir -p /var/lib/lab-extra
# Run as the practice user so they can stop it without sudo.
if [ -n "${USER:-}" ] && [ "$USER" != root ]; then
  sudo -u "$USER" bash -c 'exec -a lab-hog sleep 3600' >/dev/null 2>&1 &
else
  bash -c 'exec -a lab-hog sleep 3600' >/dev/null 2>&1 &
fi
echo $! > /var/lib/lab-extra/hog.pid
