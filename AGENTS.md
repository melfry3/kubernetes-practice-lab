# Directions for an AI agent

Use this file when a person asks you to stand up the Kubernetes practice lab from this repository.

## Goal

Leave them with a Hyper-V VM named `k8s-lab` at `192.168.77.10`. They SSH in as `candidate` with their own `lab_key`, and `lab list` works.

Follow the "Stand the lab up" section in `README.md`. Those steps are the source of truth. This file is the operating rules around them.

## Rules

- Do the host setup only if the person asked you to set up the lab. If they are studying, coach them and let them type the lab commands themselves.
- Do not open `docs/Lab-ANSWERS-spoilers.md` or files under `opt-lab/solutions/` unless they ask for the answer key.
- Do not commit private keys, password hashes, or a filled-in `setup/user-data`. The repo copies of `setup/user-data` must keep the placeholders `REPLACE_WITH_ADMIN_PUBLIC_KEY` and `REPLACE_WITH_PASSWORD_HASH`.
- Do not delete or recreate an existing VM named `k8s-lab` unless they explicitly ask to rebuild it. If it already exists, check it instead.
- Hyper-V commands that create a switch, a NAT network, or a VM need an elevated PowerShell window. If elevation is denied, stop and tell them which step needs admin rights.
- The seed ISO volume label must be `cidata`.
- After the unattended install, wait until the VM is `Off`, then remove both DVD drives before starting it again. Otherwise it can boot the installer again.
- If the console stops at `Continue with autoinstall? (yes|no)`, answer `yes`. The install waits there until someone confirms.
- If SSH reports that the remote host identification changed, remove the old saved key with `ssh-keygen -R 192.168.77.10` and retry. That happens after the VM is rebuilt.
- `provision.sh` must run as root, and `/tmp/lab-bundle` must contain `opt-lab/`, `provision.sh`, and `lab_key.pub`.

## Check an existing lab

From the Windows host:

```powershell
Get-VM k8s-lab
ssh -i C:\Labs\k8s-lab\keys\lab_key candidate@192.168.77.10 "hostname; lab list; kubectl get nodes"
```

If the keys are somewhere else, use that path. Success is hostname `k8s-lab`, 57 scenarios in `lab list`, and one Ready node named `k8s-lab`. Scenarios 52–57 are listed there but start only on the kubeadm control plane `cka-cp`.

## Confirm a new install

After `provision.sh` prints `PROVISION_DONE`, connect as `candidate` and run:

```bash
lab list
lab start 1
```

`lab start 1` should say `Setting up scenario 1` and should not print a scenario title. Then run `lab reset` if they want a clean slate before they start practicing.

## If something fails

- SSH refused or timed out: check the VM is Running and that `192.168.77.10` answers on port 22.
- The VM boots the installer again: the DVD drives are still attached.
- `provision.sh` cannot find `lab_key.pub`: the candidate public key was not copied into `/tmp/lab-bundle`.
- Report the exact command and the exact error. Do not invent a different network range or VM name.
