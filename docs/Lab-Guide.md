# Kubernetes Practical: Hands-on Lab Guide

Built for Mel Fry, Mon Dec 14, 2026 (Mountain time). The lab mirrors the Kubernetes practical on **Mon Dec 21, 2:30–3:30 PM MT**: you SSH into a Linux host with a provided private key, then build a Node.js app into a container image, deploy it to Kubernetes (K3s), and get it answering through its Service.

**Answer keys are in a separate file (Lab-ANSWERS-spoilers.pdf). Don't open it until you've passed a scenario or given up on it.**

---

## 1. The lab at a glance

| Item | Value |
|---|---|
| Lab VM | Hyper-V VM `k8s-lab` on melsdesktop (Ubuntu Server 24.04 LTS, 4 vCPU, 6 GB RAM, 40 GB disk) |
| VM address | `192.168.77.10` (fixed; private Hyper-V NAT network "K8sLab", host side 192.168.77.1) |
| Your login | `candidate`, SSH key only (no password), same shape as the interview |
| Private key | `C:\Users\melfr\labs\k8s-lab\keys\lab_key` (never open or paste it) |
| On the VM | Docker, K3s single node (containerd), kubectl, Node.js + npm, git, curl, jq, vim, nano |
| VM files | `M:\Labs\k8s-lab\vm` (Ubuntu installer ISO in `M:\Labs\k8s-lab\iso`) |
| Lab command | `lab` (`lab list`, `lab start N`, `lab next`, `lab hint N 1`, `lab check N`, `lab reset`) |

---

## 2. Start, connect, stop

All three shortcuts live in `C:\Users\melfr\labs\k8s-lab\`. Double-click them in File Explorer, or run them from a Command Prompt / Windows Terminal.

| To | Do this |
|---|---|
| Start the VM and connect | Double-click **start-lab.cmd**. It boots the VM, waits until SSH answers (about 30–60 s), then opens the SSH session. |
| Connect again (VM already on) | Double-click **connect.cmd**. Open it twice if you want a second window (handy for `docker run` in one and `curl` in the other). |
| Leave the SSH session | Type `exit`. The VM keeps running. |
| Stop the VM | Double-click **stop-lab.cmd** (clean shutdown, frees the 6 GB of RAM). |
| See it in a GUI | Start menu → **Hyper-V Manager** → `k8s-lab`. |

The VM does **not** start with Windows. Start it when you practice and stop it when you're done.

What connect.cmd runs (the same command you'll type in the interview, just with their key and host):

~~~
ssh -i "%USERPROFILE%\labs\k8s-lab\keys\lab_key" -o UserKnownHostsFile="%USERPROFILE%\labs\k8s-lab\keys\known_hosts" -o StrictHostKeyChecking=accept-new candidate@192.168.77.10
~~~

**Interview-day key tip (Windows).** If OpenSSH refuses their key with "UNPROTECTED PRIVATE KEY FILE" or "bad permissions", lock it down to just you, in PowerShell, from the folder where you saved it (replace lab_key with their file name):

~~~
icacls .\lab_key /inheritance:r
icacls .\lab_key /grant:r "$($env:USERNAME):(R)"
ssh -i .\lab_key <user>@<host>
~~~

Test this on the laptop you'll use, before the 21st.

---

## 3. Ten-minute orientation

### Linux: the 15 commands that matter here

| Command | What it does | Windows analogy |
|---|---|---|
| `pwd` | where am I | `cd` with no args |
| `ls -la` | list files, including hidden ones like `.dockerignore` | `dir /a` |
| `cd ~/app` | go to the app folder (`~` = your home) | `cd %USERPROFILE%\app` |
| `cat file` | print a file | `type file` |
| `less file` | page through a file (`q` quits, `/word` searches) | `more` |
| `nano file` | simple editor: Ctrl+O then Enter saves, Ctrl+X exits | Notepad |
| `vim file` | power editor: `i` to type, Esc then `:wq` Enter to save and quit, `:q!` to quit without saving | |
| `grep -n word file` | find lines containing word | `findstr /n` |
| `grep -rn word .` | search every file under here | `findstr /s /n` |
| `sudo command` | run as root (admin) | Run as administrator |
| `ls -l file` | owner and permissions (`rw-r--r--` = owner rw, others read) | NTFS ACLs |
| `curl http://host:port/path` | make an HTTP request | `Invoke-WebRequest` |
| `history` | what you've typed | F7 |
| Tab | autocomplete files and kubectl words | same |
| Ctrl+C | stop the running command | same |

YAML rule: **indentation is spaces, never tabs, and it matters.** A key at the wrong indent is a different setting.

### Docker: build and test the image

| Command | What it does |
|---|---|
| `docker build -t name:1.0 .` | build an image from the Dockerfile in this folder (the dot) and tag it |
| `docker images` | list images Docker has |
| `docker run --rm -p 3000:3000 name:1.0` | run it in the foreground, host port 3000 → container port 3000 (Ctrl+C stops it) |
| `curl localhost:3000` | (second window) test it |

Copy an image from Docker into K3s (the step people forget):

~~~
docker save name:1.0 | sudo k3s ctr images import -
~~~

How a Node Dockerfile usually reads:

~~~
FROM node:20-alpine          # base image with Node installed
WORKDIR /app                 # cd /app inside the image (creates it)
COPY package*.json ./        # dependency list first (better caching)
RUN npm install --omit=dev   # download the dependencies (node_modules)
COPY . .                     # then the app code
EXPOSE 3000                  # documentation only: the app's port
CMD ["node", "server.js"]    # what runs when the container starts
~~~

### Kubernetes in Azure terms

| Kubernetes | Think of it as |
|---|---|
| Cluster / node | The platform / the one VM it all runs on here |
| Pod | One running instance of your container (like one App Service instance) |
| Deployment | Desired state: "keep 1 pod of this image running" (like a VM Scale Set that self-heals) |
| Service | A stable internal load balancer; its **selector** picks pods by **label**, like an Azure LB backend pool picked by tag |
| port vs targetPort | Service front-end port vs the port the container actually listens on (LB rule frontend port vs backend port) |
| Endpoints | The LB's current backend pool. Empty = no pods matched or none Ready |
| ConfigMap / Secret | App Settings / Key Vault references, injected as environment variables |
| Namespace | A resource group: names only resolve inside it |
| Events (`kubectl describe`) | Event Viewer for that object, the first place to look |
| Probes | App Service Health check (readiness = "send me traffic?", liveness = "restart me?") |
| K3s + containerd | The cluster's **own** image store, separate from Docker's. Building with Docker doesn't put the image there; you must import it. |

---

## 4. The troubleshooting loop (use it every time)

Say each step out loud in the interview: what you're checking, what you see, what it means.

~~~
cat README.md                        # 1. what does "done" mean?
kubectl get pods -A                  # 2. what's running anywhere?
kubectl get pods                     #    STATUS + RESTARTS column
kubectl describe pod <pod-name>      # 3. read Events at the bottom, from the top down
kubectl logs <pod-name>              # 4. what did the app print?
kubectl logs <pod-name> --previous   #    ...before its last crash
kubectl get events --sort-by=.lastTimestamp
kubectl get svc,endpoints            # 5. does the Service have endpoints?
kubectl exec -it <pod-name> -- sh    # 6. look inside (exit to leave)
curl http://<CLUSTER-IP>:<PORT>      # 7. prove it through the Service
~~~

Shortcuts: `kubectl logs deploy/<name>` picks a pod for you. `kubectl get pods -w` watches live (Ctrl+C stops). `kubectl get pods -l app=<label>` filters by label. `kubectl rollout restart deploy/<name>` replaces the pods.

After **every** change: apply it, then rerun `kubectl get pods` and see what changed.

| STATUS you see | Usually means | Look at |
|---|---|---|
| ErrImagePull / ImagePullBackOff | Cluster can't find or pull the image | describe Events; `sudo k3s crictl images`; image tag; imagePullPolicy |
| CrashLoopBackOff | App starts then exits | `kubectl logs --previous` |
| CreateContainerConfigError | A referenced ConfigMap/Secret (or key) is missing | describe Events |
| Running but READY 0/1 | Readiness probe failing | describe Events ("Readiness probe failed") |
| Running, RESTARTS climbing | Liveness probe failing, or OOMKilled | describe: Last State / Reason |
| Pending | Can't schedule (resources, missing namespace/volume) | describe Events |
| All Ready but curl fails | Service selector/targetPort, or app bound to 127.0.0.1 | `kubectl get endpoints`; `kubectl logs` |

---

## 5. Using the lab command

~~~
lab list          # all 57 scenarios, with Linux / Docker / Kubernetes / CKA
lab start 1       # wipes the cluster and ~/app, then sets up scenario 1 and prints the task
lab next          # next scenario in a random round-robin of every category
lab next linux    # same, limited to Linux (also: docker, kubernetes, cka)
lab brief         # show the current task again (also in ~/app/README.md)
lab hint 1 1      # hint 1 (nudge), then 2, then 3 (nearly the answer)
lab check 1       # PASS / NOT YET, with what's still wrong and your elapsed time
lab status        # current scenario, time on it, and round-robin progress
lab reset         # clean slate; round-robin progress is kept
~~~

`lab start` always wipes everything first, so you can redo any scenario as often as you like. `lab next` draws scenarios in a random order and does not repeat one until every scenario in that round has come up once. When the round is finished, the next `lab next` starts a new shuffled round. `lab next linux`, `lab next docker`, `lab next kubernetes`, and `lab next cka` keep a separate round for that category. A manual `lab start N` does not consume or skip a round slot, and `lab reset` does not reshuffle or rewind the round. After `lab start`, `lab next`, or `lab reset`, the shell returns to `~`. Other `lab` commands leave the current directory unchanged.

The catalog order is Linux and SSH first (1–11), then Docker (12–19), then Kubernetes (20–41), with the timed rehearsals at 42–43, then the CKA gap sprint at 44–57. Days 1–4 of that sprint (44–51) run on this K3s VM. Days 5–8 (52–57) need the kubeadm VMs in `docs/CKA-Sprint-Guide.md`. If you already practiced the original 16 Kubernetes labs, they moved: old 1–12 are now 21–32, old 13 is now 20, old 14 is now 33, old 15 is now 42, and old 16 is now 43. If you already used the previous 43-scenario catalog, Docker 12 is now 16, Docker 13–16 are now 12–15, Kubernetes 20–31 are now 21–32, and Kubernetes 32 is now 20.

For Kubernetes scenarios 20, 22 through 25, and 27 through 41, setup also builds the scenario image and imports it into K3s. After `lab start`, confirm that image is present before you debug the pod:

```bash
grep -n image ~/app/k8s/*.yaml
sudo k3s crictl images
```

If the Deployment's image is not listed, setup did not leave it in K3s. Build and import it from `~/app` with `docker build -t IMAGE:TAG .` and `docker save IMAGE:TAG | sudo k3s ctr images import -`. A Windows copy of the lab can drop the executable bit on the setup scripts; provisioning restores it, and `lab start` runs those scripts with bash even when the bit is missing. Kubernetes scenarios 21, 26, 42, and 43 expect you to build the image yourself. Linux and Docker scenarios do not use the cluster.

You have passwordless `sudo` on the lab VM (you'll need it for `sudo k3s ctr images import`). **Typing `sudo cat /opt/lab/solutions/...` is cheating.**

---

## 6. Guided walkthroughs: Kubernetes scenarios 21 to 23

These three walkthroughs are the original first Kubernetes labs. They are now numbered 21, 22, and 23. Start with Linux 1–11 and Docker 12–19 if you want the host and image basics first.

### Scenario 21: First deploy (build, import, run)

**What you'll practice:** the exact baseline the interview asks for. Goal: do it without notes in under 10 minutes by Dec 20.

**Step 1. Start and read.**

~~~
lab start 21
cd ~/app
ls -la
cat README.md
~~~

You'll see `server.js` (the app), `package.json` (its dependency list, like a packages.config), `Dockerfile`, `.dockerignore`, and `k8s/` with two manifests. Say out loud: "Deliverable: the hello-api pod Ready and curl through the Service returning ok:true."

**Step 2. Read before you change anything.**

~~~
cat server.js          # look for the PORT (3000) and the listen address (0.0.0.0)
cat Dockerfile         # base image, npm install, CMD
cat k8s/deployment.yaml
cat k8s/service.yaml
~~~

What to notice: the Deployment uses image `hello-api:1.0` with `imagePullPolicy: IfNotPresent` and `containerPort: 3000`. The pod label is `app: hello-api`. The Service selects `app: hello-api`, listens on `port: 80` and forwards to `targetPort: 3000` (and a `nodePort: 30080` so you can also open it from Windows).

**Step 3. Build the image.**

~~~
docker build -t hello-api:1.0 .
docker images | grep hello
~~~

The first build downloads Express (npm install), so it takes 10–30 seconds. Why: the image is the "installer package" Kubernetes will run.

Optional sanity check, the habit that saves time in the interview: run it in Docker first.

~~~
docker run --rm -d -p 3000:3000 --name test1 hello-api:1.0
curl localhost:3000
docker rm -f test1
~~~

**Step 4. Deploy it.**

~~~
kubectl apply -f k8s/
kubectl get pods
~~~

Wait 10–20 seconds and run `kubectl get pods` again. You'll see **ErrImagePull** or **ImagePullBackOff**. This is the planted lesson.

**Step 5. Diagnose.**

~~~
kubectl describe pod -l app=hello-api
~~~

Scroll to **Events**. You'll see "Failed to pull image "hello-api:1.0" ... pull access denied" (it tried Docker Hub). Ask: what images does K3s have?

~~~
sudo k3s crictl images | grep hello
~~~

Nothing. Explain out loud: "K3s runs containerd with its own image store. My Docker build is only in Docker's store, so the kubelet tried the public registry and failed." (Windows analogy: you installed the app on one server, but the farm pulls from a different share.)

**Step 6. Import the image into K3s.**

~~~
docker save hello-api:1.0 | sudo k3s ctr images import -
sudo k3s crictl images | grep hello
~~~

`docker save` writes the image as a tar stream; the pipe hands it to containerd's importer. Now the image shows as `docker.io/library/hello-api:1.0`.

**Step 7. Get the pod to retry now** (otherwise it waits out its back-off timer):

~~~
kubectl delete pod -l app=hello-api
kubectl get pods -w
~~~

The Deployment immediately creates a replacement pod. Wait for `1/1 Running`, then Ctrl+C.

**Step 8. Prove it through the Service.**

~~~
kubectl get svc hello-api
curl http://<CLUSTER-IP>          # the CLUSTER-IP column, port 80
kubectl get endpoints hello-api   # shows <pod-ip>:3000
~~~

Expected: `{"ok":true,"service":"hello-api","message":"Hello from hello-api"}`. From Windows you can also browse to http://192.168.77.10:30080 (the NodePort).

**Step 9. Check.**

~~~
lab check 21
~~~

**Say in the interview:** "Pods Running isn't done. Done is a 200 through the Service." Then repeat the scenario from `lab start 21` without this page.

### Scenario 22: The :latest trap (ErrImagePull even though the image is there)

**Step 1.**

~~~
lab start 22
cd ~/app && cat README.md
kubectl get pods
~~~

The pod is in ErrImagePull/ImagePullBackOff. This time the image **was** imported. Confirm that, so you don't chase the wrong problem:

~~~
sudo k3s crictl images | grep orders
~~~

It's there as `orders-api:latest`.

**Step 2. Read the Events and the manifest.**

~~~
kubectl describe pod -l app=orders-api | tail -15
grep -n image k8s/deployment.yaml
kubectl get deploy orders-api -o yaml | grep -i pull
~~~

The manifest says `image: orders-api:latest` and sets **no** imagePullPolicy. Kubernetes filled in **imagePullPolicy: Always**. The rule: tag `:latest` or no tag with no policy means Always. Always means "check the registry every time," and there is no registry for this image, so the pull fails even though containerd has a local copy.

**Step 3. Fix it (pick one; know both).**

Option A, set the policy. Edit with nano:

~~~
nano k8s/deployment.yaml
~~~

Under `image: orders-api:latest`, add a line with the **same indentation** as `image:`:

~~~
          image: orders-api:latest
          imagePullPolicy: IfNotPresent
~~~

Save (Ctrl+O, Enter) and exit (Ctrl+X). Then:

~~~
kubectl apply -f k8s/deployment.yaml
kubectl get pods -w
~~~

Option B, the better habit: use a real version tag. `IfNotPresent` is the default for any tag other than latest.

~~~
docker tag orders-api:latest orders-api:1.0
docker save orders-api:1.0 | sudo k3s ctr images import -
sed -i 's|orders-api:latest|orders-api:1.0|' k8s/deployment.yaml
kubectl delete deploy orders-api
kubectl apply -f k8s/deployment.yaml
~~~

Why the delete: the Deployment was created with :latest, so Kubernetes stored imagePullPolicy: Always on it. Changing only the tag keeps that stored Always, and the pod still tries to pull. Recreating the Deployment lets Kubernetes pick the default for :1.0, which is IfNotPresent.

**Step 4. Verify.**

~~~
kubectl get svc orders-api
curl http://<CLUSTER-IP>
lab check 22
~~~

**Say in the interview:** "Using :latest is the trap: the default pull policy becomes Always. I'd pin a version tag." Azure analogy: deploying "latest" from ACR with no pinned version.

### Scenario 23: The Service that goes nowhere

**Step 1.**

~~~
lab start 23
kubectl get pods
kubectl logs deploy/catalog-api
~~~

The pod is `1/1 Running` and the log says "listening on 0.0.0.0:3000". The app is healthy.

**Step 2. Test through the Service.**

~~~
kubectl get svc catalog-api
curl http://<CLUSTER-IP>
~~~

"Connection refused." Since the app's fine, the problem is the wiring between the Service and the pod.

**Step 3. Check the backend pool.**

~~~
kubectl get endpoints catalog-api
~~~

ENDPOINTS reads `<none>`: the Service has matched no pods. A Service finds pods only by **labels**. Compare them:

~~~
kubectl get svc catalog-api -o wide       # the SELECTOR column
kubectl get pods --show-labels            # the LABELS column
~~~

The Service selects `app=catalog-api`, but the pod is labeled `app=catalog`. They have to match exactly. (Azure: a backend pool that targets a tag no VM has.)

**Step 4. Fix the selector.**

~~~
nano k8s/service.yaml        # change   app: catalog-api   to   app: catalog
kubectl apply -f k8s/service.yaml
kubectl get endpoints catalog-api
~~~

Now there's an endpoint, but look at its port: `10.42.x.x:8080`. Test again:

~~~
curl http://<CLUSTER-IP>
~~~

Still refused. **targetPort** is 8080, but the app listens on 3000 (the logs said so).

**Step 5. Fix targetPort.**

~~~
nano k8s/service.yaml        # targetPort: 8080  ->  targetPort: 3000
kubectl apply -f k8s/service.yaml
kubectl get endpoints catalog-api     # now <pod-ip>:3000
curl http://<CLUSTER-IP>
lab check 23
~~~

**The three ports, said out loud:** "The Service listens on `port` 80, forwards to `targetPort`, which must be the port the app really listens on (3000). `containerPort` in the Deployment is mostly documentation." Two faults stacked on one object is typical: fix one, re-test, find the next.

---

## 7. Scenario briefs (no walkthroughs except 21 to 23; use the loop and the hints)

Old Kubernetes numbers, if you already did those labs: 1→21, 2→22, 3→23, 4→24, 5→25, 6→26, 7→27, 8→28, 9→29, 10→30, 11→31, 12→32, 13→20, 14→33, 15→42, 16→43.

If you already used the previous 43-scenario catalog: Docker 12→16, 13→12, 14→13, 15→14, 16→15; Kubernetes 20→21, 21→22, 22→23, 23→24, 24→25, 25→26, 26→27, 27→28, 28→29, 29→30, 30→31, 31→32, 32→20. Linux 1–11, Docker 17–19, and Kubernetes 33–43 kept their numbers.

| # | Category | Scenario | Target | What it trains |
|---|---|---|---|---|
| 1 | Linux | SSH practice: key file permissions | 10 min | sshd ignores keys when `.ssh` or `authorized_keys` is too open. Practice directory only. |
| 2 | Linux | Find and edit a nested config file | 10 min | `ls`, `find`, `grep`, and editing a file that is not in the top folder. |
| 3 | Linux | sudo: write a root-owned file | 10 min | A file you can read but cannot change without `sudo`. |
| 4 | Linux | File permissions and ownership | 15 min | `chmod +x`, `chown`, and why a root-owned file rejects writes. |
| 5 | Linux | PATH: command not found | 10 min | `echo $PATH` and putting a directory on PATH for a login shell. |
| 6 | Linux | Install a missing package | 10 min | `apt-get install` for a command that is not on the host yet. |
| 7 | Linux | Find and stop a runaway process | 10 min | `ps`, `pgrep`, and `kill`. |
| 8 | Linux | Port already in use | 15 min | `ss -lntp`, free the port, start the real app. |
| 9 | Linux | Read the log and fix the config | 15 min | The log names the bad value; fix the config and restart. |
| 10 | Linux | Environment variables | 10 min | The process needs `APP_MODE=lab` in its environment. |
| 11 | Linux | systemd service will not start | 20 min | `systemctl status`, `journalctl -u`, unit file, `daemon-reload`. |
| 12 | Docker | Build the image | 10 min | `docker build -t name:tag .` |
| 13 | Docker | Run a container and publish the port | 10 min | `docker run -p 3000:3000` |
| 14 | Docker | Tag an existing image | 10 min | `docker tag` without rebuilding. |
| 15 | Docker | Save an image to a tar file | 10 min | `docker save`, the same idea as exporting before a K3s import. |
| 16 | Docker | Read and fix a Dockerfile | 15 min | CMD filename and `npm install` in the image. |
| 17 | Docker | Rebuild after a code change | 15 min | Source changed; the running container still has the old image. |
| 18 | Docker | Container logs: missing environment | 15 min | `docker logs`, then rerun with `-e`. |
| 19 | Docker | npm dependencies missing from package.json | 15 min | `require('express')` needs the dependency in package.json. |
| 20 | Kubernetes | kubectl can't reach the cluster | 15 min | The kubeconfig trap on a fresh host, plus checking which image tags K3s really has. |
| 21 | Kubernetes | First deploy: build, import, run | 20 min | Build, import into K3s, apply, curl the Service. |
| 22 | Kubernetes | The :latest trap | 20 min | `:latest` defaults to imagePullPolicy Always. |
| 23 | Kubernetes | The Service that goes nowhere | 20 min | Selector and targetPort. |
| 24 | Kubernetes | Listening on the wrong address | 15 min | Pod Ready and endpoints present, yet curl fails. Read what the app says it's listening on. |
| 25 | Kubernetes | CrashLoopBackOff: missing config | 15 min | The app exits at startup. Logs (and `--previous`), plus wiring config into a Deployment. |
| 26 | Kubernetes | Dockerfile from the junk drawer | 20 min | Read a Dockerfile line by line. Test with `docker run` before Kubernetes. Rebuild and re-import after changes. |
| 27 | Kubernetes | Health checks that lie | 15 min | Readiness vs liveness probes, and reading probe failures in Events. |
| 28 | Kubernetes | OOMKilled | 15 min | A container killed with no app error. Last State / Reason / exit code 137, and resources.limits. |
| 29 | Kubernetes | Wrong namespace | 15 min | `kubectl get pods -A`, `-n <ns>`, and why a Service only sees pods in its own namespace. |
| 30 | Kubernetes | Non-root user, permission denied | 20 min | Linux file ownership inside images; fix it without running as root. |
| 31 | Kubernetes | Secret key typo | 10 min | CreateContainerConfigError, and reading a Secret's keys. |
| 32 | Kubernetes | Two services can't talk (DNS) | 20 min | Service DNS names, Service port vs container port, and `kubectl exec ... -- wget` from inside a pod. |
| 33 | Kubernetes | Malformed URL in the config | 15 min | CrashLoopBackOff from a bad config value: `kubectl logs --previous`, tracing an env var back to its ConfigMap, and why a ConfigMap change needs `kubectl rollout restart`. |
| 34 | Kubernetes | Ingress host does not match | 20 min | Service works in-cluster; Ingress host must match the name you curl. |
| 35 | Kubernetes | Persistent volume not mounted | 20 min | PVC Bound is not enough; the Deployment must mount it. |
| 36 | Kubernetes | Job never completes | 15 min | Job command and `kubectl logs job/...`. |
| 37 | Kubernetes | Init container never finishes | 15 min | Pod stays in Init until the init container succeeds. |
| 38 | Kubernetes | ConfigMap file mounted at the wrong path | 15 min | Volume mount path must match the file the app reads. |
| 39 | Kubernetes | Pending: CPU request too large | 15 min | Scheduler Events when requests exceed the node. |
| 40 | Kubernetes | Deployment scaled to zero | 10 min | `replicas: 0` means no pods and no endpoints. |
| 41 | Kubernetes | Startup probe never succeeds | 15 min | startupProbe path and port. |
| 42 | Kubernetes | Combined A: ship notes-api | 30 min, timed | Three planted faults plus the import. Narrate out loud. |
| 43 | Kubernetes | Combined B: exam rehearsal | 60 min, timed | Four layers of faults. Full dress rehearsal: talk the whole time, Google allowed, no AI. |
| 44 | CKA | RBAC least-privilege Role and ClusterRole | 20 min | Role, RoleBinding, ClusterRole, ClusterRoleBinding, `kubectl auth can-i --as`. |
| 45 | CKA | Taints, tolerations and node affinity | 20 min | Tolerate `NoSchedule` and require `disk=ssd`. Do not remove the taint. |
| 46 | CKA | Rolling updates, rollbacks and HPA | 25 min | `kubectl rollout undo`, then an HPA at 50% CPU. |
| 47 | CKA | Static PV PVC binding and reclaim policy | 20 min | Bind a Retain ReadWriteOnce PV and mount the claim. |
| 48 | CKA | Dynamic StorageClass and default class | 20 min | Fix the provisioner, `WaitForFirstConsumer`, and the default class. |
| 49 | CKA | Default-deny NetworkPolicy and selective ingress | 25 min | Default deny in `shop`; allow only labeled clients from `team=frontend`. |
| 50 | CKA | Egress NetworkPolicy with DNS allowed | 25 min | Allow DNS and one backend; block the other Service. |
| 51 | CKA | Gateway API path routing and traffic split | 30 min | `Gateway` listener 8000 and `HTTPRoute` for `/blue`, `/green`, and `/split`. |
| 52 | CKA | Bootstrap a 2-node kubeadm cluster | 40 min | kubeadm init, CNI, worker join. Runs on `cka-cp`. |
| 53 | CKA | Zero-downtime kubeadm minor upgrade | 45 min | Drain, upgrade control plane, then worker, from v1.32 to v1.33. |
| 54 | CKA | etcd snapshot backup and restore | 35 min | `etcdctl snapshot save` and restore to a new data dir. |
| 55 | CKA | Helm, Kustomize and CRDs | 30 min | Helm value overrides, `kubectl apply -k`, CRD and custom resource. |
| 56 | CKA | Fix a NotReady worker node | 25 min | kubelet drop-in on `cka-w1`; `systemctl`, `journalctl`, `crictl`. |
| 57 | CKA | Recover a broken control-plane static pod | 25 min | API server manifest; `crictl logs` while kubectl is down. |

Rules: start with `lab start N` or `lab next`, read `~/app/README.md`, and run the loop. Wait at least 5 minutes before `lab hint N 1`. When you change code or the Dockerfile, rebuild with a **new tag** (1.1, 1.2...). For Kubernetes, import the new tag and update `image:` in the manifest, so you never wonder which version is running.

---

## 8. Practice schedule (Dec 14–21, about 8 hours total)

Fitted around your calendar: Tue Dec 15 Docusign 8:45 AM and Vertafore 1:00 PM; Wed Dec 16 Lockheed Martin 3:30 PM; Fri Dec 18 last Microsoft day. Times are suggestions; the order matters more.

| Day | Session (MT) | Do |
|---|---|---|
| Mon Dec 14 | evening, 30 min | Connect with start-lab.cmd. Do section 3. Read section 4. |
| Tue Dec 15 | evening, 45 min | Original Kubernetes scenario 1 (now 21) with the walkthrough, then again without it. |
| Wed Dec 16 | morning, 90 min | Scenario 21 from memory (target 15 min). Scenarios 22 and 23 with walkthroughs, then once each without. |
| Thu Dec 17 | 90 min | Scenarios 24, 25, 26, 27. Narrate out loud as if Ryan's watching. |
| Fri Dec 18 | 60–90 min | Scenarios 28, 29, 30. Redo any you needed hint 3 for. |
| Sat Dec 19 | 2 hours | Scenarios 31, 32, 20, 33, then Combined A (42) timed at 30 min. |
| Sun Dec 20 | 90 min | Combined B (43): full 60-minute rehearsal with a timer, talking the whole time. Then scenario 21 speed run (under 10 min). After that, Linux 1–11 and Docker 12–19, or `lab next`. |
| Mon Dec 21 | morning, 20 min | Warm-up: scenario 21 speed run. On the interview laptop, test Google Meet "share entire screen", close Copilot and any AI extensions, and test `ssh -i` with a key. |

---

## 9. How the real host may differ (ask, don't assume)

- **README first.** Their README defines "done". Restate it aloud.
- **Ask:** "Is this K3s? Is Docker on this host? Which namespace should I use? Anything off-limits?"
- **No Docker?** They may use `nerdctl`, `podman` or `buildah`; the build syntax is nearly the same, and the import step still applies. Google "k3s import image from docker".
- **kubectl permission denied** or "connection refused localhost:8080": kubeconfig problem (scenario 20). `sudo k3s kubectl ...` works as a fallback.
  kubectl reads `~/.kube/config` (or `$KUBECONFIG`). K3s writes `/etc/rancher/k3s/k3s.yaml`, and only root can read it. Give your user a readable copy:

  ```bash
  mkdir -p ~/.kube
  sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
  sudo chown $USER: ~/.kube/config
  chmod 600 ~/.kube/config
  ```

  If the task says kubectl must work without sudo, the fallback is not enough.
- **One change at a time**, then re-check. Say what changed.
- **Finish line:** `curl` through the Service, and say what it returned.

---

## 10. Quick reference card

~~~
# image
docker build -t app:1.1 .
docker run --rm -p 3000:3000 app:1.1          # test locally (Ctrl+C)
docker save app:1.1 | sudo k3s ctr images import -
sudo k3s crictl images | grep app

# deploy and inspect
kubectl apply -f k8s/
kubectl get pods,svc,endpoints
kubectl describe pod <pod>
kubectl logs <pod> [--previous]
kubectl get events --sort-by=.lastTimestamp
kubectl exec -it <pod> -- sh
kubectl rollout restart deploy/<name>
kubectl -n <ns> get all
kubectl get deploy <name> -o yaml

# prove it
kubectl get svc <name>
curl http://<CLUSTER-IP>:<PORT>/
~~~
