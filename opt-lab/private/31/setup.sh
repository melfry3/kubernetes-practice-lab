set -u
. /opt/lab/private/common.sh
build_import "$APP/backend" backend:1.0
build_import "$APP/frontend" frontend:1.0
kubectl apply -f "$APP/k8s/" >/dev/null
