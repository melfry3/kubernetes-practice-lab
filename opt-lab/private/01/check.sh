d="$home/app/ssh-practice/.ssh"
k="$d/authorized_keys"
if [ ! -d "$d" ] || [ ! -f "$k" ]; then fail "practice SSH files are missing"; else
  dm=$(stat -c '%a' "$d"); km=$(stat -c '%a' "$k")
  [ "$dm" = 700 ] && pass ".ssh is mode 700" || fail ".ssh is mode $dm, expected 700"
  [ "$km" = 600 ] && pass "authorized_keys is mode 600" || fail "authorized_keys is mode $km, expected 600"
  owner=$(stat -c '%U' "$k")
  [ "$owner" = "$user" ] && pass "authorized_keys owned by $user" || fail "authorized_keys owned by $owner"
fi
