f=/var/lib/lab-extra/status
if [ ! -f "$f" ]; then fail "$f is missing"
elif grep -qx unlocked "$f"; then pass "$f contains unlocked"
else fail "$f does not contain unlocked (got: $(cat "$f"))"; fi
