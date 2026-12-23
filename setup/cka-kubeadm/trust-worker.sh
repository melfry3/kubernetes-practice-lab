#!/usr/bin/env bash
# Run on cka-cp as root after both VMs are provisioned.
# Copies the control-plane lab key onto the worker so setup scripts can SSH as root.
set -euo pipefail
PUB=/var/lib/lab/cka_id.pub
WORKER="${1:-192.168.77.21}"
[ -f "$PUB" ] || { echo "missing $PUB; run provision-cka-cp.sh first"; exit 1; }
echo "On the worker, as labadmin, install this key for root SSH:"
echo
cat "$PUB"
echo
echo "Then on cka-w1:"
echo "  sudo install -d -m 700 /root/.ssh"
echo "  echo '<paste the key>' | sudo tee -a /root/.ssh/authorized_keys"
echo "  sudo chmod 600 /root/.ssh/authorized_keys"
echo
echo "Or from Windows, after worker provision has labadmin SSH:"
echo "  scp the printed key and append it to root authorized_keys on 192.168.77.21"
echo "Worker address expected: $WORKER"
