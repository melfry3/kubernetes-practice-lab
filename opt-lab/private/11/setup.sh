set -u
# install deps so the unit can start once the path is fixed
( cd "$APP" && npm install --omit=dev >/dev/null )
UNIT=/etc/systemd/system/lab-notes.service
HOME_DIR=$(dirname "$APP")
cat > "$UNIT" <<EOF
[Unit]
Description=Lab notes service
After=network.target
[Service]
Type=simple
WorkingDirectory=$APP
ExecStart=/usr/bin/env node $APP/note-server.js
Restart=no
[Install]
WantedBy=multi-user.target
EOF
if command -v systemctl >/dev/null && systemctl daemon-reload >/dev/null 2>&1; then
  systemctl start lab-notes.service >/dev/null 2>&1 || true
fi
