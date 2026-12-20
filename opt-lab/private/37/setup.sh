set -u
. /opt/lab/private/common.sh
build_import "$APP" ledger-api:1.0
kubectl apply -f "$APP/k8s/" >/dev/null
