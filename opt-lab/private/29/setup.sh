set -u
. /opt/lab/private/common.sh
build_import "$APP" billing-api:1.0
kubectl apply -f "$APP/k8s/" >/dev/null 2>&1 || true
