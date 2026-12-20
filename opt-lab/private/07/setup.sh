set -u
. /opt/lab/private/common.sh
mkdir -p /var/lib/lab-extra
# Copy sleep to a binary named lab-hog so comm and argv both show lab-hog.
# exec -a only rewrites argv[0]; pgrep -a still matches the kernel comm (sleep).
install -m 755 /bin/sleep /var/lib/lab-extra/lab-hog
# Run as the practice user so they can stop it without sudo.
if [ -n "${USER:-}" ] && [ "$USER" != root ]; then
  pid=$(start_bg_as_user "$USER" /var/lib/lab-extra/lab-hog 3600)
else
  /var/lib/lab-extra/lab-hog 3600 >/dev/null 2>&1 &
  pid=$!
fi
echo "$pid" > /var/lib/lab-extra/hog.pid
