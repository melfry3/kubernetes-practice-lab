if command -v tree >/dev/null 2>&1 && tree --version >/dev/null 2>&1; then
  pass "tree is installed"
else
  fail "tree is not installed (sudo apt-get install -y tree)"
fi
