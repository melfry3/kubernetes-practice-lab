script="$home/app/bin/report.sh"
out="$home/app/data/out.txt"
if [ ! -x "$script" ]; then fail "report.sh is not executable"; else pass "report.sh is executable"; fi
if [ ! -f "$out" ]; then fail "out.txt missing"; else
  owner=$(stat -c '%U' "$out")
  [ "$owner" = "$user" ] && pass "out.txt owned by $user" || fail "out.txt owned by $owner, expected $user"
  grep -qx OK "$out" && pass "out.txt contains OK" || fail "out.txt does not contain OK (run the script after fixing ownership)"
fi
