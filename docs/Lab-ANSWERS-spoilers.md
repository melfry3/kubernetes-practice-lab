# Kubernetes Lab: ANSWER KEY (SPOILERS)

**Spoilers. Open only after you pass a scenario or give up on it.**

Each answer lists the planted faults and one set of commands that makes `lab check` pass. Other fixes are fine too, as long as `lab check` passes. Run the commands from `~/app` unless a step says otherwise.

Old Kubernetes numbers, if you already did those labs: 1→21, 2→22, 3→23, 4→24, 5→25, 6→26, 7→27, 8→28, 9→29, 10→30, 11→31, 12→32, 13→20, 14→33, 15→42, 16→43.

If you already used the previous 43-scenario catalog: Docker 12→16, 13→12, 14→13, 15→14, 16→15; Kubernetes 20→21, 21→22, 22→23, 23→24, 24→25, 25→26, 26→27, 27→28, 28→29, 29→30, 30→31, 31→32, 32→20. Linux 1–11, Docker 17–19, and Kubernetes 33–43 kept their numbers.

## 1. SSH practice: key file permissions

Category: Linux

Fault: practice .ssh is 777 and authorized_keys is 666, so sshd would ignore the key.
Fix: chmod 700 the directory and chmod 600 the key file.

~~~
chmod 700 ~/app/ssh-practice/.ssh
chmod 600 ~/app/ssh-practice/.ssh/authorized_keys
lab check 1
~~~

## 2. Find and edit a nested config file

Category: Linux

Fault: nested service.conf has MODE=broken. Fix: find the file and set MODE=ready.

~~~
find ~/app -name service.conf
# edit MODE=ready in that file
lab check 2
~~~

## 3. sudo: write a root-owned file

Category: Linux

Fault: status file is root-owned and says locked. Fix: echo unlocked | sudo tee /var/lib/lab-extra/status

~~~
echo unlocked | sudo tee /var/lib/lab-extra/status
lab check 3
~~~

## 4. File permissions and ownership

Category: Linux

Fault: report.sh not executable; out.txt owned by root. Fix: chmod +x and sudo chown the data file, then run the script.

~~~
sudo chown $USER: ~/app/data/out.txt
chmod +x ~/app/bin/report.sh
~/app/bin/report.sh
lab check 4
~~~

## 5. PATH: command not found

Category: Linux

Fault: /opt/lab-extra/bin is not on PATH. Fix: add it to PATH in ~/.profile or ~/.bashrc.

~~~
echo 'export PATH="/opt/lab-extra/bin:$PATH"' >> ~/.profile
bash -lc lab-hello
lab check 5
~~~

## 6. Install a missing package

Category: Linux

Fault: tree is not installed. Fix: sudo apt-get update && sudo apt-get install -y tree

~~~
sudo apt-get update && sudo apt-get install -y tree
lab check 6
~~~

## 7. Find and stop a runaway process

Category: Linux

Fault: lab-hog sleep process left running. Fix: pkill -f lab-hog

~~~
ps aux | grep lab-hog
# or: pgrep -af lab-hog
kill <pid>
lab check 7
~~~

## 8. Port already in use

Category: Linux

Fault: dummy server holds port 8080. Fix: kill the blocker, npm install, node server.js, curl 8080.

~~~
ss -lntp | grep 8080
kill <blocker-pid>
cd ~/app && npm install --omit=dev && node server.js &
lab check 8
~~~

## 9. Read the log and fix the config

Category: Linux

Fault: MODE=stagingg in etc/app.conf. Log shows unknown mode. Fix: MODE=production and rerun run.sh.

~~~
cat ~/app/logs/run.log
# set MODE=production in ~/app/etc/app.conf
~/app/run.sh
lab check 9
~~~

## 10. Environment variables

Category: Linux

Fault: APP_MODE is unset so the app exits. Fix: npm install && APP_MODE=lab node server.js

~~~
cd ~/app && npm install --omit=dev
APP_MODE=lab node server.js &
lab check 10
~~~

## 11. systemd service will not start

Category: Linux

Fault: ExecStart points at note-server.js which does not exist. Fix: point it at server.js, daemon-reload, start the unit.

~~~
sudo sed -i "s|note-server.js|server.js|" /etc/systemd/system/lab-notes.service
sudo systemctl daemon-reload
sudo systemctl enable --now lab-notes
lab check 11
~~~

## 12. Build the image

Category: Docker

Fault: image not built. Fix: docker build -t docker-build:1.0 .

~~~
docker build -t docker-build:1.0 .
lab check 12
~~~

## 13. Run a container and publish the port

Category: Docker

Fault: container started without -p 3000:3000. Fix: rerun with the port mapping.

~~~
docker rm -f docker-run
docker run -d --name docker-run -p 3000:3000 docker-run:1.0
lab check 13
~~~

## 14. Tag an existing image

Category: Docker

Fault: image exists only as docker-tag:build. Fix: docker tag docker-tag:build docker-tag:1.0

~~~
docker tag docker-tag:build docker-tag:1.0
lab check 14
~~~

## 15. Save an image to a tar file

Category: Docker

Fault: image not saved. Fix: docker save -o ~/app/docker-save-1.0.tar docker-save:1.0

~~~
docker save -o ~/app/docker-save-1.0.tar docker-save:1.0
lab check 15
~~~

## 16. Read and fix a Dockerfile

Category: Docker

Fault: CMD index.js and no npm install. Fix Dockerfile, build docker-fix:1.0, run -p 3000:3000.

~~~
Fix the Dockerfile (npm install, CMD server.js), then:
docker build -t docker-fix:1.0 .
docker run -d -p 3000:3000 docker-fix:1.0
lab check 16
~~~

## 17. Rebuild after a code change

Category: Docker

Fault: running container still uses the old image that says version 1. Fix: rebuild, replace container, publish 3000.

~~~
docker build -t docker-rebuild:1.1 .
docker rm -f docker-rebuild
docker run -d --name docker-rebuild -p 3000:3000 docker-rebuild:1.1
lab check 17
~~~

## 18. Container logs: missing environment

Category: Docker

Fault: container started without API_TOKEN, logs show FATAL. Fix: rerun with -e API_TOKEN=lab-token -p 3000:3000.

~~~
docker logs docker-logs
docker rm -f docker-logs
docker run -d --name docker-logs -e API_TOKEN=lab-token -p 3000:3000 docker-logs:1.0
lab check 18
~~~

## 19. npm dependencies missing from package.json

Category: Docker

Fault: package.json has no express dependency. Fix: add express, rebuild docker-npm:1.0, run with -p 3000:3000.

~~~
Add express to package.json dependencies, then:
docker build -t docker-npm:1.0 .
docker run -d -p 3000:3000 docker-npm:1.0
lab check 19
~~~

## 20. kubectl can't reach the cluster

Faults: ~/.kube/config missing (k3s.yaml root-only); manifest tag 1.0 but imported tag v1. Fix: copy kubeconfig, fix tag.

~~~
mkdir -p ~/.kube
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
sudo chown $USER: ~/.kube/config
chmod 600 ~/.kube/config
sed -i 's|status-api:1.0|status-api:v1|' k8s/deployment.yaml
kubectl apply -f k8s/
lab check 20
~~~

## 21. First deploy: build, import, run

Fault: image built with Docker is not visible to K3s (containerd).
Fix: docker build -t hello-api:1.0 . ; docker save hello-api:1.0 | sudo k3s ctr images import - ; kubectl apply -f k8s/ ; kubectl delete pod -l app=hello-api.

~~~
docker build -t hello-api:1.0 .
docker save hello-api:1.0 | sudo k3s ctr images import -
kubectl apply -f k8s/
lab check 21
~~~

## 22. The :latest trap (ErrImagePull)

Fault: image orders-api:latest with no imagePullPolicy -> defaults to Always -> tries Docker Hub -> ErrImagePull, though the image is imported.
Fix: imagePullPolicy: IfNotPresent (or Never), or retag to orders-api:1.0, import, update the manifest.

~~~
sed -i 's|image: orders-api:latest|image: orders-api:latest\n          imagePullPolicy: IfNotPresent|' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 22
~~~

## 23. The Service that goes nowhere

Faults: Service selector app=catalog-api but pods are app=catalog; targetPort 8080 but app listens on 3000.
Fix: selector app: catalog, targetPort: 3000, apply.

~~~
sed -i 's|app: catalog-api|app: catalog|; s|targetPort: 8080|targetPort: 3000|' k8s/service.yaml
kubectl apply -f k8s/service.yaml
lab check 23
~~~

## 24. Listening on the wrong address

Fault: app listens on 127.0.0.1 (HOST default). Fix: env HOST=0.0.0.0 or change code and rebuild as profile-api:1.1.

~~~
perl -0pi -e 's/(          ports:)/          env:\n            - name: HOST\n              value: "0.0.0.0"\n$1/' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 24
~~~

## 25. CrashLoopBackOff: missing config

Fault: app exits without GREETING; ConfigMap exists in k8s/ but was never applied or referenced. Fix: apply configmap.yaml, add envFrom configMapRef greeting-config.

~~~
kubectl apply -f k8s/configmap.yaml
perl -0pi -e 's/(          ports:)/          envFrom:\n            - configMapRef:\n                name: greeting-config\n$1/' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 25
~~~

## 26. Dockerfile from the junk drawer

Faults: CMD index.js (file is server.js); no npm install; host node_modules (broken express stub) copied in, no .dockerignore. Fix Dockerfile + .dockerignore, rebuild, import, apply.

~~~
printf 'FROM node:20-alpine\nWORKDIR /app\nCOPY package*.json ./\nRUN npm install --omit=dev\nCOPY . .\nCMD ["node", "server.js"]\n' > Dockerfile
printf 'node_modules\n' > .dockerignore
docker build -t inventory-api:1.0 .
docker save inventory-api:1.0 | sudo k3s ctr images import -
kubectl apply -f k8s/
lab check 26
~~~

## 27. Health checks that lie

Faults: readiness on /ready (404), liveness on tcp 8080 (nothing listening). Fix: both to /health on 3000.

~~~
sed -i 's|path: /ready|path: /health|' k8s/deployment.yaml
perl -0pi -e 's/tcpSocket:\n(\s+)port: 8080/httpGet:\n$1path: \/health\n$1port: 3000/' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 27
~~~

## 28. OOMKilled

Fault: memory limit 64Mi, app allocates ~96 MB at startup -> OOMKilled (137). Fix: limit 256Mi.

~~~
sed -i 's|memory: "64Mi"|memory: "256Mi"|; s|memory: "32Mi"|memory: "128Mi"|' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 28
~~~

## 29. Wrong namespace

Faults: namespace billing doesn't exist; Service in default can't select pods in billing. Fix: create ns, move Service to billing.

~~~
kubectl create namespace billing
sed -i 's|namespace: default|namespace: billing|' k8s/service.yaml
kubectl apply -f k8s/
kubectl delete svc billing-api -n default
lab check 29
~~~

## 30. Non-root user, permission denied

Fault: USER node can't write /app/data (root-owned). Fix: mkdir+chown in Dockerfile before USER, rebuild 1.1, import, update image.

~~~
sed -i 's|^USER node|RUN mkdir -p /app/data \&\& chown -R node:node /app/data\nUSER node|' Dockerfile
docker build -t audit-api:1.1 .
docker save audit-api:1.1 | sudo k3s ctr images import -
sed -i 's|audit-api:1.0|audit-api:1.1|' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 30
~~~

## 31. Secret key typo

Fault: secretKeyRef key api-key vs secret key api_key -> CreateContainerConfigError. Fix key name.

~~~
sed -i 's|key: api-key|key: api_key|' k8s/deployment.yaml
kubectl apply -f k8s/deployment.yaml
lab check 31
~~~

## 32. Two services can't talk (DNS)

Fault: BACKEND_URL http://inventory-backend:8080 but Service is 'backend' on port 80. Fix: http://backend/items.

~~~
sed -i 's|http://inventory-backend:8080/items|http://backend/items|' k8s/frontend.yaml
kubectl apply -f k8s/frontend.yaml
lab check 32
~~~

## 33. Malformed URL in the config

Faults: ConfigMap UPSTREAM_URL is "http//inventory-svc:8080/items": missing the colon after http (new URL() throws TypeError: Invalid URL, code ERR_INVALID_URL, so the pod CrashLoops), and the host/port are wrong too (the Service is "inventory" on port 80).
Fix: set UPSTREAM_URL to http://inventory/items, apply, then kubectl rollout restart deploy/pricing-api (env from a ConfigMap is read only at pod start).

~~~
sed -i 's|http//inventory-svc:8080/items|http://inventory/items|' k8s/configmap.yaml
kubectl apply -f k8s/configmap.yaml
kubectl rollout restart deploy/pricing-api
lab check 33
~~~

## 34. Ingress host does not match

Category: Kubernetes

Fault: Ingress host is shop.wrong.local. Fix: host shop.k8s-lab.local and apply.

~~~
sed -i "s/shop.wrong.local/shop.k8s-lab.local/" k8s/ingress.yaml
kubectl apply -f k8s/ingress.yaml
lab check 34
~~~

## 35. Persistent volume not mounted

Category: Kubernetes

Fault: PVC exists and is seeded, but the Deployment does not mount it at /data. Fix: add volume + volumeMount.

~~~
Mount PVC notes-data at /data in the Deployment, apply, lab check 35
~~~

## 36. Job never completes

Category: Kubernetes

Fault: Job command runs migrate.js but the image has seed.js. Fix: command node seed.js and recreate the Job.

~~~
Change the Job command to node seed.js, delete and recreate the Job, lab check 36
~~~

## 37. Init container never finishes

Category: Kubernetes

Fault: init container mounts the ConfigMap at /cfg but tests /config/ready. Fix: mountPath /config.

~~~
Change the init container mountPath from /cfg to /config, apply, lab check 37
~~~

## 38. ConfigMap file mounted at the wrong path

Category: Kubernetes

Fault: ConfigMap mounted at /etc/config but the app reads /etc/settings/app.json. Fix: mountPath /etc/settings.

~~~
Change mountPath from /etc/config to /etc/settings, apply, lab check 38
~~~

## 39. Pending: CPU request too large

Category: Kubernetes

Fault: requests.cpu 32 is more than the node has, so the pod stays Pending. Fix: lower the CPU request.

~~~
Lower requests.cpu from 32 to 50m, apply, lab check 39
~~~

## 40. Deployment scaled to zero

Category: Kubernetes

Fault: replicas: 0 so no pods exist. Fix: scale to 1 and apply.

~~~
Set replicas: 1, apply, lab check 40
~~~

## 41. Startup probe never succeeds

Category: Kubernetes

Fault: startupProbe path /started returns 404. Fix: path /health on port 3000.

~~~
Point startupProbe at /health on port 3000, apply, lab check 41
~~~

## 42. Combined A: ship notes-api (timed)

Faults: no npm install in Dockerfile; imagePullPolicy Always; Service targetPort 8080; plus image import needed.

~~~
sed -i 's|^COPY package\*.json ./|COPY package*.json ./\nRUN npm install --omit=dev|' Dockerfile
docker build -t notes-api:1.0 .
docker save notes-api:1.0 | sudo k3s ctr images import -
sed -i 's|imagePullPolicy: Always|imagePullPolicy: IfNotPresent|' k8s/deployment.yaml
sed -i 's|targetPort: 8080|targetPort: 3000|' k8s/service.yaml
kubectl apply -f k8s/
lab check 42
~~~

## 43. Combined B: exam rehearsal, tasks-api (60 min)

Faults: import needed; configMapRef tasks-config vs tasks-configmap; Dockerfile copies to /src while WORKDIR /app; env PORT=8080 vs probe/service 3000.

~~~
printf 'FROM node:20-alpine\nWORKDIR /app\nCOPY package*.json ./\nRUN npm install --omit=dev\nCOPY . .\nEXPOSE 3000\nCMD ["node", "server.js"]\n' > Dockerfile
docker build -t tasks-api:1.0 .
docker save tasks-api:1.0 | sudo k3s ctr images import -
sed -i 's|name: tasks-config$|name: tasks-configmap|' k8s/deployment.yaml
perl -0pi -e 's/          env:\n            - name: PORT\n              value: "8080"\n//' k8s/deployment.yaml
kubectl apply -f k8s/
lab check 43
~~~

## 44. RBAC least-privilege Role and ClusterRole

Category: CKA

Fault: ServiceAccount deploy-bot cannot list pods or nodes. The planted Role only allows get pods.
Fix: Role and RoleBinding for pods in team-a; ClusterRole and ClusterRoleBinding for nodes. No write or Secret access.

~~~
kubectl -n team-a create role pod-reader --verb=get,list,watch --resource=pods
kubectl -n team-a create rolebinding deploy-bot-pods --role=pod-reader --serviceaccount=team-a:deploy-bot
kubectl create clusterrole node-reader --verb=get,list --resource=nodes
kubectl create clusterrolebinding deploy-bot-nodes --clusterrole=node-reader --serviceaccount=team-a:deploy-bot
lab check 44
~~~

## 45. Taints, tolerations and node affinity

Category: CKA

Fault: the node is tainted cka-lab=true:NoSchedule and labeled disk=ssd. Deployment web has no matching toleration or affinity.
Fix: add both to the pod template. Leave the taint and label in place.

~~~
# add toleration for cka-lab:NoSchedule and required nodeAffinity disk=ssd
kubectl apply -f k8s/web.yaml
lab check 45
~~~

## 46. Rolling updates, rollbacks and HPA

Category: CKA

Fault: checkout was rolled to nginx:cka-broken-rollout. HPA is missing.
Fix: rollout undo, then HPA at 50% CPU, min 1, max 4.

~~~
kubectl rollout undo deploy/checkout
kubectl autoscale deploy/checkout --name=checkout --cpu=50% --min=1 --max=4
lab check 46
~~~

## 47. Static PV PVC binding and reclaim policy

Category: CKA

Fault: PVC asks for 2Gi ReadWriteMany; the PV is 1Gi ReadWriteOnce. The Deployment mounts the claim at /data.
Fix: match the PVC to the PV and mount it at /usr/share/nginx/html.

~~~
# logs-pvc.yaml: ReadWriteOnce, 1Gi, storageClassName manual
# logs.yaml: mountPath /usr/share/nginx/html
kubectl delete pvc logs-pvc
kubectl apply -f k8s/
lab check 47
~~~

## 48. Dynamic StorageClass and default class

Category: CKA

Fault: StorageClass fast-local has a dummy provisioner and Immediate binding, and it is not default. No consumer mounts app-data.
Fix: rancher.io/local-path, WaitForFirstConsumer, mark fast-local default, unmark local-path, run a consumer that mounts /data.

~~~
kubectl delete sc fast-local
# apply corrected fast-local, switch default annotations, create Deployment app-data
kubectl apply -f k8s/
lab check 48
~~~

## 49. Default-deny NetworkPolicy and selective ingress

Category: CKA

Fault: shop has no NetworkPolicy.
Fix: default-deny ingress, then allow role=client pods from namespaces labeled team=frontend.

~~~
# apply default-deny-ingress and allow-clients in namespace shop
lab check 49
~~~

## 50. Egress NetworkPolicy with DNS allowed

Category: CKA

Fault: worker egress is unrestricted.
Fix: allow UDP/TCP 53 to CoreDNS and TCP 80 to backend only.

~~~
# apply worker-egress NetworkPolicy in namespace secure
lab check 50
~~~

## 51. Gateway API path routing and traffic split

Category: CKA

Create Gateway lab-gw (listener port 8000) and HTTPRoute lab-route in namespace edge. /blue to echo-blue, /green to echo-green, /split weighted 50/50.

~~~
# apply Gateway lab-gw (class traefik) and HTTPRoute lab-route
lab check 51
~~~

## 52. Bootstrap a 2-node kubeadm cluster

Category: CKA

The cluster is reset. Initialize with kubeadm, install Flannel, join cka-w1, copy admin.conf.

~~~
sudo kubeadm init --apiserver-advertise-address=192.168.77.20 --pod-network-cidr=10.244.0.0/16
mkdir -p ~/.kube && sudo cp /etc/kubernetes/admin.conf ~/.kube/config && sudo chown $USER: ~/.kube/config
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml
# join command on cka-w1
lab check 52
~~~

## 53. Zero-downtime kubeadm minor upgrade

Category: CKA

Upgrade both nodes from v1.32 to v1.33 with kubeadm, draining one node at a time.

~~~
# control plane: drain, kubeadm upgrade apply, kubelet/kubectl, uncordon
# worker: drain, kubeadm upgrade node, kubelet, uncordon
lab check 53
~~~

## 54. etcd snapshot backup and restore

Category: CKA

Save /opt/etcd-backup.db, delete restore-me, restore to /var/lib/etcd-restore, point etcd.yaml at that data dir.

~~~
sudo ETCDCTL_API=3 etcdctl snapshot save /opt/etcd-backup.db --endpoints=https://127.0.0.1:2379 --cacert=/etc/kubernetes/pki/etcd/ca.crt --cert=/etc/kubernetes/pki/etcd/server.crt --key=/etc/kubernetes/pki/etcd/server.key
# restore and edit etcd.yaml hostPath
lab check 54
~~~

## 55. Helm, Kustomize and CRDs

Category: CKA

~~~
helm upgrade --install web ./chart --set replicaCount=2 --set image.tag=1.27-alpine
kubectl apply -k kustomize/overlays/prod
kubectl apply -f k8s/widget-crd.yaml
# create Widget sample with spec.size=3
lab check 55
~~~

## 56. Fix a NotReady worker node

Category: CKA

Fault: cka-w1 kubelet drop-in points at config.yaml.broken.
Fix: restore the config path, daemon-reload, restart kubelet.

~~~
# on cka-w1
sudo sed -i 's|config.yaml.broken|config.yaml|' /etc/systemd/system/kubelet.service.d/10-kubeadm.conf
sudo systemctl daemon-reload && sudo systemctl restart kubelet
lab check 56
~~~

## 57. Recover a broken control-plane static pod

Category: CKA

Fault: kube-apiserver --tls-cert-file points at apiserver.crt.missing.
Fix: restore /etc/kubernetes/pki/apiserver.crt in the static pod manifest.

~~~
sudo crictl ps -a
# edit /etc/kubernetes/manifests/kube-apiserver.yaml
lab check 57
~~~

