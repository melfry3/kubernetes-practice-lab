# Kubernetes Lab: ANSWER KEY (SPOILERS)

**Spoilers. Open only after you pass a scenario or give up on it.**

Each answer lists the planted faults and one set of commands, tested end to end, that makes `lab check` pass. Other fixes are fine too, as long as `lab check` passes. Run the commands from `~/app`.

## 1. First deploy: build, import, run

Fault: image built with Docker is not visible to K3s (containerd).
Fix: docker build -t hello-api:1.0 . ; docker save hello-api:1.0 | sudo k3s ctr images import - ; kubectl apply -f k8s/ ; kubectl delete pod -l app=hello-api.

~~~
docker build -t hello-api:1.0 .
docker save hello-api:1.0 | sudo k3s ctr images import -
kubectl apply -f k8s/
lab check 1
~~~

## 2. The :latest trap (ErrImagePull)

Fault: image orders-api:latest with no imagePullPolicy -> defaults to Always -> tries Docker Hub -> ErrImagePull, though the image is imported.
Fix: imagePullPolicy: IfNotPresent (or Never), or retag to orders-api:1.0, import, update the manifest.

~~~
sed -i 's|image: orders-api:latest|image: orders-api:latest\n          imagePullPolicy: IfNotPresent|' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 2
~~~

## 3. The Service that goes nowhere

Faults: Service selector app=catalog-api but pods are app=catalog; targetPort 8080 but app listens on 3000.
Fix: selector app: catalog, targetPort: 3000, apply.

~~~
sed -i 's|app: catalog-api|app: catalog|; s|targetPort: 8080|targetPort: 3000|' k8s/service.yaml
kubectl apply -f k8s/service.yaml
lab check 3
~~~

## 4. Listening on the wrong address

Fault: app listens on 127.0.0.1 (HOST default). Fix: env HOST=0.0.0.0 or change code and rebuild as profile-api:1.1.

~~~
perl -0pi -e 's/(          ports:)/          env:\n            - name: HOST\n              value: "0.0.0.0"\n$1/' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 4
~~~

## 5. CrashLoopBackOff: missing config

Fault: app exits without GREETING; ConfigMap exists in k8s/ but was never applied or referenced. Fix: apply configmap.yaml, add envFrom configMapRef greeting-config.

~~~
kubectl apply -f k8s/configmap.yaml
perl -0pi -e 's/(          ports:)/          envFrom:\n            - configMapRef:\n                name: greeting-config\n$1/' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 5
~~~

## 6. Dockerfile from the junk drawer

Faults: CMD index.js (file is server.js); no npm install; host node_modules (broken express stub) copied in, no .dockerignore. Fix Dockerfile + .dockerignore, rebuild, import, apply.

~~~
printf 'FROM node:20-alpine\nWORKDIR /app\nCOPY package*.json ./\nRUN npm install --omit=dev\nCOPY . .\nCMD ["node", "server.js"]\n' > Dockerfile
printf 'node_modules\n' > .dockerignore
docker build -t inventory-api:1.0 .
docker save inventory-api:1.0 | sudo k3s ctr images import -
kubectl apply -f k8s/
lab check 6
~~~

## 7. Health checks that lie

Faults: readiness on /ready (404), liveness on tcp 8080 (nothing listening). Fix: both to /health on 3000.

~~~
sed -i 's|path: /ready|path: /health|' k8s/deployment.yaml
perl -0pi -e 's/tcpSocket:\n(\s+)port: 8080/httpGet:\n$1path: \/health\n$1port: 3000/' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 7
~~~

## 8. OOMKilled

Fault: memory limit 64Mi, app allocates ~96 MB at startup -> OOMKilled (137). Fix: limit 256Mi.

~~~
sed -i 's|memory: "64Mi"|memory: "256Mi"|; s|memory: "32Mi"|memory: "128Mi"|' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 8
~~~

## 9. Wrong namespace

Faults: namespace billing doesn't exist; Service in default can't select pods in billing. Fix: create ns, move Service to billing.

~~~
kubectl create namespace billing
sed -i 's|namespace: default|namespace: billing|' k8s/service.yaml
kubectl apply -f k8s/
kubectl delete svc billing-api -n default
lab check 9
~~~

## 10. Non-root user, permission denied

Fault: USER node can't write /app/data (root-owned). Fix: mkdir+chown in Dockerfile before USER, rebuild 1.1, import, update image.

~~~
sed -i 's|^USER node|RUN mkdir -p /app/data \&\& chown -R node:node /app/data\nUSER node|' Dockerfile
docker build -t audit-api:1.1 .
docker save audit-api:1.1 | sudo k3s ctr images import -
sed -i 's|audit-api:1.0|audit-api:1.1|' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 10
~~~

## 11. Secret key typo

Fault: secretKeyRef key api-key vs secret key api_key -> CreateContainerConfigError. Fix key name.

~~~
sed -i 's|key: api-key|key: api_key|' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 11
~~~

## 12. Two services can't talk (DNS)

Fault: BACKEND_URL http://inventory-backend:8080 but Service is 'backend' on port 80. Fix: http://backend/items.

~~~
sed -i 's|http://inventory-backend:8080/items|http://backend/items|' k8s/frontend.yaml
kubectl apply -f k8s/frontend.yaml
lab check 12
~~~

## 13. kubectl can't reach the cluster

Faults: ~/.kube/config missing (k3s.yaml root-only); manifest tag 1.0 but imported tag v1. Fix: copy kubeconfig, fix tag.

~~~
mkdir -p ~/.kube
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
sudo chown $USER: ~/.kube/config
chmod 600 ~/.kube/config
sed -i 's|status-api:1.0|status-api:v1|' k8s/deployment.yaml
kubectl apply -f k8s/
lab check 13
~~~

## 14. Malformed URL in the config

Faults: ConfigMap UPSTREAM_URL is "http//inventory-svc:8080/items": missing the colon after http (new URL() throws TypeError: Invalid URL, code ERR_INVALID_URL, so the pod CrashLoops), and the host/port are wrong too (the Service is "inventory" on port 80).
Fix: set UPSTREAM_URL to http://inventory/items, apply, then kubectl rollout restart deploy/pricing-api (env from a ConfigMap is read only at pod start).

~~~
sed -i 's|http//inventory-svc:8080/items|http://inventory/items|' k8s/configmap.yaml
kubectl apply -f k8s/configmap.yaml
kubectl rollout restart deploy/pricing-api
lab check 14
~~~

## 15. Combined A: ship notes-api (timed)

Faults: no npm install in Dockerfile; imagePullPolicy Always; Service targetPort 8080; plus image import needed.

~~~
sed -i 's|^COPY package\*.json ./|COPY package*.json ./\nRUN npm install --omit=dev|' Dockerfile
docker build -t notes-api:1.0 .
docker save notes-api:1.0 | sudo k3s ctr images import -
sed -i 's|imagePullPolicy: Always|imagePullPolicy: IfNotPresent|' k8s/deployment.yaml
sed -i 's|targetPort: 8080|targetPort: 3000|' k8s/service.yaml
kubectl apply -f k8s/
lab check 15
~~~

## 16. Combined B: exam rehearsal, tasks-api (60 min)

Faults: import needed; configMapRef tasks-config vs tasks-configmap; Dockerfile copies to /src while WORKDIR /app; env PORT=8080 vs probe/service 3000.

~~~
printf 'FROM node:20-alpine\nWORKDIR /app\nCOPY package*.json ./\nRUN npm install --omit=dev\nCOPY . .\nEXPOSE 3000\nCMD ["node", "server.js"]\n' > Dockerfile
docker build -t tasks-api:1.0 .
docker save tasks-api:1.0 | sudo k3s ctr images import -
sed -i 's|name: tasks-config$|name: tasks-configmap|' k8s/deployment.yaml
perl -0pi -e 's/          env:\n            - name: PORT\n              value: "8080"\n//' k8s/deployment.yaml
kubectl apply -f k8s/
lab check 16
~~~

