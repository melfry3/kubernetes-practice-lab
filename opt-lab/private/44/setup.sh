set -u
. /opt/lab/private/common.sh
require_k3s_cluster || exit 1
kubectl create namespace team-a >/dev/null
kubectl label namespace team-a lab.cka=true --overwrite >/dev/null
kubectl apply -f "$APP/k8s/deploy-bot.yaml" >/dev/null
# A leftover Role that is too weak, so the candidate has to inspect and fix access.
kubectl -n team-a create role pod-reader --verb=get --resource=pods >/dev/null
