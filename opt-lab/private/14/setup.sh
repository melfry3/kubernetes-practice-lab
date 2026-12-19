set -u
. /opt/lab/private/common.sh
build_import "$APP/inventory" inventory:1.0
build_import "$APP/pricing" pricing-api:1.0
kubectl apply -f "$APP/k8s/" >/dev/null
