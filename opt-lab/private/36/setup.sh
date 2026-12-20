set -u
. /opt/lab/private/common.sh
build_import "$APP" seed-job:1.0
kubectl apply -f "$APP/k8s/job.yaml" >/dev/null
