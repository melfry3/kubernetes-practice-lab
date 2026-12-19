set -u
. /opt/lab/private/common.sh
build_import "$APP" status-api:v1
rm -f "$(dirname "$APP")/.kube/config"
