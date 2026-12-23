set -u
. /opt/lab/private/common.sh
require_k3s_cluster || exit 1
node=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
kubectl label node "$node" disk=ssd cka-lab=true --overwrite >/dev/null
kubectl taint node "$node" cka-lab=true:NoSchedule --overwrite >/dev/null
kubectl apply -f "$APP/k8s/web.yaml" >/dev/null
