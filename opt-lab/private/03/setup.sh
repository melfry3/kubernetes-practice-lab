set -u
mkdir -p /var/lib/lab-extra
echo locked > /var/lib/lab-extra/status
chown root:root /var/lib/lab-extra/status
chmod 644 /var/lib/lab-extra/status
