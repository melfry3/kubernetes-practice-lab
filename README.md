# Kubernetes practice lab

Hands-on Kubernetes scenarios on a single-node K3s VM. Each scenario starts broken. Diagnose it, fix it, and check it with `lab check`.

## Contents

- `opt-lab/` is the lab engine, the 16 scenarios, hints, and solutions.
- `provision.sh` installs the lab on the VM.
- `setup/user-data` and `setup/meta-data` are the Ubuntu autoinstall files. Fill in the two placeholders before building the seed ISO.
- `setup/create-vm.ps1` creates the Hyper-V VM, the internal switch, and the NAT network.
- `docs/Lab-Guide.md` is the walkthrough guide.
- `docs/lab-notes.html` is the one-page notes sheet.
- `docs/Lab-ANSWERS-spoilers.md` is the answer key. Don't open it until you have passed a scenario or given up on it.
- Scenario titles are removed from the `lab start` screen.
- `AGENTS.md` tells an AI agent how to stand the lab up and how to check it.

## Stand the lab up

This builds a new Hyper-V VM on Windows. You need an elevated PowerShell window, about 6 GB of free RAM, and about 45 GB of disk.

1. Enable Hyper-V, then reboot.

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V -All
```

2. Clone this repo and make a folder for the VM files.

```powershell
git clone https://github.com/melfry3/kubernetes-practice-lab.git
cd kubernetes-practice-lab
New-Item -ItemType Directory -Force -Path C:\Labs\k8s-lab\iso, C:\Labs\k8s-lab\keys | Out-Null
```

3. Download the [Ubuntu Server 24.04.5 ISO](https://releases.ubuntu.com/24.04.5/ubuntu-24.04.5-live-server-amd64.iso) and save it as `C:\Labs\k8s-lab\iso\ubuntu-24.04.5-live-server-amd64.iso`.

4. Create two SSH keys. `admin_key` is for the install user `labadmin`. `lab_key` is for the practice user `candidate`.

```powershell
ssh-keygen -t ed25519 -f C:\Labs\k8s-lab\keys\admin_key -N '""' -C k8s-lab-admin
ssh-keygen -t ed25519 -f C:\Labs\k8s-lab\keys\lab_key -N '""' -C k8s-lab
```

5. Fill in `setup/user-data`. Replace `REPLACE_WITH_ADMIN_PUBLIC_KEY` with the single line in `C:\Labs\k8s-lab\keys\admin_key.pub`. Replace `REPLACE_WITH_PASSWORD_HASH` with a SHA-512 hash. In WSL, `openssl passwd -6` prints one. Keep the quotes around the hash.

6. Build the seed ISO. The volume label must be `cidata`. From WSL, in the folder that contains `user-data` and `meta-data`:

```bash
xorriso -as mkisofs -output seed.iso -volid cidata -joliet -rock user-data meta-data
```

Copy `seed.iso` to `C:\Labs\k8s-lab\iso\seed.iso`.

7. Create the VM. Run this from an elevated PowerShell window in the repo folder.

```powershell
powershell -ExecutionPolicy Bypass -File .\setup\create-vm.ps1
Start-VM k8s-lab
```

When the script finishes, it prints the SSH address `192.168.77.10` and the folders for the keys, ISOs, VM disk, and repo. The practice key is `C:\Labs\k8s-lab\keys\lab_key`.

The installer runs unattended and powers the VM off when it finishes. Wait until `Get-VM k8s-lab` shows `Off`. That usually takes several minutes.

If the VM console stops at `Continue with autoinstall? (yes|no)`, type `yes` and press Enter. Ubuntu asks this when `autoinstall` is not on the kernel command line. The install does not continue until that answer.

If SSH says `REMOTE HOST IDENTIFICATION HAS CHANGED`, the saved host key is from an earlier VM at `192.168.77.10`. Remove it with `ssh-keygen -R 192.168.77.10`, then connect again.

8. Remove the install discs so the VM boots from its disk, then start it.

```powershell
Get-VMDvdDrive -VMName k8s-lab | Remove-VMDvdDrive
Start-VM k8s-lab
```

9. Copy the lab onto the VM and install it. From the repo folder:

```powershell
scp -i C:\Labs\k8s-lab\keys\admin_key -r opt-lab provision.sh C:\Labs\k8s-lab\keys\lab_key.pub labadmin@192.168.77.10:~/
ssh -i C:\Labs\k8s-lab\keys\admin_key labadmin@192.168.77.10
```

Then on the VM:

```bash
sudo rm -rf /tmp/lab-bundle
sudo mkdir -p /tmp/lab-bundle
sudo cp -a ~/opt-lab ~/provision.sh ~/lab_key.pub /tmp/lab-bundle/
sudo bash /tmp/lab-bundle/provision.sh
```

Wait for `PROVISION_DONE`.

10. Connect as the practice user and confirm the lab answers.

```powershell
ssh -i C:\Labs\k8s-lab\keys\lab_key candidate@192.168.77.10
```

```bash
lab list
lab start 1
```

`lab start 1` should print `Setting up scenario 1` with no scenario title.

## Commands

```bash
lab list
lab start N
lab hint N 1
lab check N
lab reset
```
