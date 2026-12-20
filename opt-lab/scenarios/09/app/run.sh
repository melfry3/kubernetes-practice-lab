#!/bin/bash
cd "$(dirname "$0")"
mkdir -p logs
MODE=$(awk -F= '/^MODE=/{print $2}' etc/app.conf)
if [ "$MODE" != production ]; then
  echo "FATAL: unknown mode: $MODE" >> logs/run.log
  exit 1
fi
echo ready >> logs/run.log
sleep 3600 &
echo $! > run.pid
