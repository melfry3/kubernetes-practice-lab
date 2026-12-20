tarf="$home/app/docker-save-1.0.tar"
if [ ! -s "$tarf" ]; then fail "missing $tarf"; else pass "tar file exists"; fi
if docker load -i "$tarf" 2>/dev/null | grep -q 'docker-save:1.0'; then
  pass "docker load can read docker-save:1.0 from the tar"
else
  fail "tar is not a docker save of docker-save:1.0"
fi
