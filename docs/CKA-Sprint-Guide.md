# CKA 10-Day Gap Sprint

Hands-on schedule for Certified Kubernetes Administrator practice. Days 1–4 run on the existing single-node K3s VM `k8s-lab`. Days 5–8 use a second pair of Hyper-V VMs, `cka-cp` and `cka-w1`, bootstrapped with kubeadm. Days 9–10 are timed simulator practice.

Keep `docs/Lab-ANSWERS-spoilers.md` closed until you pass a scenario or give up on it.

## Catalog

| Day | Scenarios | Where | Focus |
|---|---|---|---|
| 1 | 44, 45 | `k8s-lab` K3s | RBAC; taints, tolerations, node affinity |
| 2 | 46, 47, 48 | `k8s-lab` K3s | Rollouts and HPA; static PV/PVC; StorageClass |
| 3 | 49, 50 | `k8s-lab` K3s | Ingress and egress NetworkPolicy |
| 4 | 51 | `k8s-lab` K3s | Gateway API (`GatewayClass`, `Gateway` listener 8000, `HTTPRoute`) |
| 5 | 52 | `cka-cp` / `cka-w1` | kubeadm bootstrap, CNI, worker join |
| 6 | 53, 54 | kubeadm cluster | Minor upgrade; etcd snapshot and restore |
| 7 | 55, 56 | kubeadm cluster | Helm, Kustomize, CRDs; NotReady worker |
| 8 | 57 | kubeadm cluster | Broken control-plane static pod |
| 9 | — | killer.sh or equivalent | Timed simulator, first pass |
| 10 | — | killer.sh or equivalent | Timed simulator, review misses |

`lab list` shows the new scenarios with category `CKA`. `lab next cka` draws only that category. Scenario titles stay hidden on `lab start`.

## Days 1–4: pull and re-provision `k8s-lab`

On Windows, update the repo, then copy the lab onto the existing VM. Do not delete `k8s-lab`.

```powershell
cd <repo>
git pull
scp -i C:\Labs\k8s-lab\keys\admin_key -r opt-lab provision.sh C:\Labs\k8s-lab\keys\lab_key.pub labadmin@192.168.77.10:~/
ssh -i C:\Labs\k8s-lab\keys\admin_key labadmin@192.168.77.10
```

On the VM:

```bash
sudo rm -rf /tmp/lab-bundle
sudo mkdir -p /tmp/lab-bundle
sudo cp -a ~/opt-lab ~/provision.sh ~/lab_key.pub /tmp/lab-bundle/
sudo bash /tmp/lab-bundle/provision.sh
```

Wait for `PROVISION_DONE`. Re-provisioning keeps the VM and reinstalls `/opt/lab`. It also enables Traefik Gateway API support for scenario 51.

Then as `candidate`:

```bash
lab list
lab start 44
```

`lab start 44` should print `Setting up scenario 44` with no title. `lab list` should include scenarios 44–57. Scenarios 52–57 refuse to start on this K3s VM and tell you to use the kubeadm cluster.

Practice loop, same as the original labs:

```bash
lab start N
lab hint N 1
lab check N
lab reset
```

`lab reset` removes node taints and labels added by scenario 45, extra StorageClasses, Gateway objects in user namespaces, and leftover PersistentVolumes.

## Days 5–8: 2-node kubeadm VMs

Each VM is 2 vCPU and 3 GB RAM. Together with `k8s-lab` that is about 12 GB of guest RAM. Stop `k8s-lab` while you run the kubeadm pair if the host is tight.

Addresses:

| VM | Address | Role |
|---|---|---|
| `cka-cp` | `192.168.77.20` | control plane, lab engine |
| `cka-w1` | `192.168.77.21` | worker |

They use the same Hyper-V switch `K8sLab` and NAT as `k8s-lab`.

### Build the seed ISOs

Fill in the same two placeholders used by `setup/user-data`: `REPLACE_WITH_ADMIN_PUBLIC_KEY` and `REPLACE_WITH_PASSWORD_HASH`. Keep the repo copies as placeholders. Edit copies, or replace the placeholders only in the files you feed to `xorriso`.

From WSL, in `setup/cka-kubeadm/cka-cp`:

```bash
xorriso -as mkisofs -output cka-cp-seed.iso -volid cidata -joliet -rock user-data meta-data
```

Repeat in `setup/cka-kubeadm/cka-w1` for `cka-w1-seed.iso`. Copy both ISOs to `C:\Labs\k8s-lab\iso\`. The volume label must be `cidata`.

### Create the VMs

Elevated PowerShell, from the repo folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\setup\cka-kubeadm\create-cka-vms.ps1
Start-VM cka-cp, cka-w1
```

Wait until each VM is `Off`. If the console stops at `Continue with autoinstall? (yes|no)`, type `yes`. Then remove the DVD drives and start the VMs:

```powershell
Get-VMDvdDrive -VMName cka-cp | Remove-VMDvdDrive
Get-VMDvdDrive -VMName cka-w1 | Remove-VMDvdDrive
Start-VM cka-cp, cka-w1
```

If SSH reports that the remote host identification changed:

```powershell
ssh-keygen -R 192.168.77.20
ssh-keygen -R 192.168.77.21
```

### Provision packages, then trust the worker

Copy the bundle to each VM. Use `admin_key` and user `labadmin`.

On `cka-cp`:

```bash
sudo mkdir -p /tmp/cka-bundle
# copy opt-lab, lab_key.pub, versions.env, install-runtime.sh, provision-cka-cp.sh into /tmp/cka-bundle
sudo bash /tmp/cka-bundle/provision-cka-cp.sh
```

On `cka-w1`:

```bash
sudo mkdir -p /tmp/cka-bundle
# copy lab_key.pub, versions.env, install-runtime.sh, provision-cka-w1.sh
sudo bash /tmp/cka-bundle/provision-cka-w1.sh
```

Control-plane provision prints `/var/lib/lab/cka_id.pub`. Append that public key to `/root/.ssh/authorized_keys` on `cka-w1` so lab setup can repair the worker. `setup/cka-kubeadm/trust-worker.sh` prints the same steps.

SSH as the practice user:

```powershell
ssh -i C:\Labs\k8s-lab\keys\lab_key candidate@192.168.77.20
```

```bash
lab start 52
```

Scenario 52 resets kubeadm on both nodes. You initialize the cluster yourself. Scenarios 53–57 will initialize a cluster if one is not already up, then plant that day's fault.

### Snapshots

Take a clean checkpoint after provision and before Day 5:

```powershell
Checkpoint-VM -Name cka-cp -SnapshotName cka-clean
Checkpoint-VM -Name cka-w1 -SnapshotName cka-clean
```

Revert both VMs together so the control plane and worker stay in the same state:

```powershell
Restore-VMSnapshot -VMName cka-cp -Name cka-clean
Restore-VMSnapshot -VMName cka-w1 -Name cka-clean
```

Take another checkpoint after a successful `lab check 52` named `cka-bootstrapped` if you want to skip bootstrap on later days.

## Days 9–10: timed simulator

Use a full CKA simulator (killer.sh or the same style of timed cluster tasks). Sit for the real clock. Use only the official docs site the exam allows. After the first pass, redo every task you missed or finished slowly. Keep a short list of commands you still look up: `kubeadm upgrade`, etcd snapshot flags, `kubectl auth can-i`, NetworkPolicy DNS egress, and Gateway API parentRefs.

## Commands

```bash
lab list
lab start 44
lab next cka
lab hint 44 1
lab check 44
lab reset
```
