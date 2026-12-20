set -u
. /opt/lab/private/common.sh
build_import "$APP" notes-api:1.0
kubectl apply -f "$APP/k8s/pvc.yaml" >/dev/null
# seed the volume with a helper pod
kubectl apply -f - >/dev/null <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: notes-seed
spec:
  restartPolicy: Never
  containers:
    - name: seed
      image: notes-api:1.0
      imagePullPolicy: IfNotPresent
      command: ["sh", "-c", "echo hello-from-pvc > /data/message.txt"]
      volumeMounts:
        - name: data
          mountPath: /data
  volumes:
    - name: data
      persistentVolumeClaim:
        claimName: notes-data
EOF
for i in $(seq 1 40); do
  phase=$(kubectl get pod notes-seed -o jsonpath='{.status.phase}' 2>/dev/null || true)
  [ "$phase" = Succeeded ] && break
  sleep 2
done
kubectl delete pod notes-seed --ignore-not-found --wait=false >/dev/null 2>&1 || true
kubectl apply -f "$APP/k8s/deployment.yaml" -f "$APP/k8s/service.yaml" >/dev/null
