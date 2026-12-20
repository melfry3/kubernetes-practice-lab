set -u
. /opt/lab/private/common.sh
build_import "$APP" greeting-api:1.0
kubectl apply -f "$APP/k8s/deployment.yaml" -f "$APP/k8s/service.yaml" >/dev/null
