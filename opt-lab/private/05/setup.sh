set -u
mkdir -p /opt/lab-extra/bin
cat > /opt/lab-extra/bin/lab-hello <<'EOF'
#!/bin/bash
echo hello-from-path
EOF
chmod 755 /opt/lab-extra/bin/lab-hello
