set -u
. /opt/lab/private/common.sh
build_import "$APP" orders-api:latest
kubectl apply -f "$APP/k8s/" >/dev/null
