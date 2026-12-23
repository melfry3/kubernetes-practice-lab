set -u
. /opt/lab/private/common.sh
require_k3s_cluster || exit 1
kubectl apply -f "$APP/k8s/shop.yaml" >/dev/null
kubectl apply -f "$APP/k8s/clients.yaml" >/dev/null
kubectl -n shop rollout status deploy/api --timeout=90s >/dev/null
kubectl -n clients rollout status deploy/good --timeout=90s >/dev/null
kubectl -n clients rollout status deploy/bad --timeout=90s >/dev/null
# probe pod in default, used by lab check
kubectl apply -f - >/dev/null <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: netpol-probe
  labels:
    app: netpol-probe
spec:
  containers:
    - name: curl
      image: curlimages/curl:8.11.1
      command: ["sleep", "3600"]
EOF
kubectl wait --for=condition=Ready pod/netpol-probe --timeout=90s >/dev/null
