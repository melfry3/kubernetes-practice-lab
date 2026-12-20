log="$home/app/logs/run.log"
pidf="$home/app/run.pid"
if [ -f "$log" ] && grep -q '^ready$' "$log"; then pass "run.log shows ready"
else fail "run.log does not show ready (read the log and fix the config)"; fi
if [ -f "$pidf" ] && kill -0 "$(cat "$pidf")" 2>/dev/null; then pass "service process is running"
else fail "service process is not running"; fi
