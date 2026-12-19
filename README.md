# Kubernetes practice lab

Hands-on Kubernetes scenarios on a single-node K3s VM. Each scenario starts broken. Diagnose it, fix it, and check it with `lab check`.

## Contents

- `opt-lab/` is the lab engine, the 16 scenarios, hints, and solutions.
- `provision.sh` installs the lab on the VM.
- `docs/Lab-Guide.md` is the setup and walkthrough guide.
- `docs/lab-notes.html` is the one-page notes sheet.
- `docs/Lab-ANSWERS-spoilers.md` is the answer key. Don't open it until you have passed a scenario or given up on it.
- `pending-corrections/lab-root` is a prepared change that removes scenario titles from the `lab start` screen. It is not applied yet.

## Commands

```bash
lab list
lab start N
lab hint N 1
lab check N
```
