set -u
if dpkg -s tree >/dev/null 2>&1; then
  DEBIAN_FRONTEND=noninteractive apt-get remove -y -qq tree >/dev/null 2>&1 || true
fi
echo 1 > /var/lib/lab/installed-tree
