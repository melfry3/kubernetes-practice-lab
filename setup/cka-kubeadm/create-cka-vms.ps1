# Creates the two CKA kubeadm Hyper-V VMs: cka-cp and cka-w1.
# Run from an elevated PowerShell window, after Hyper-V is enabled.
# Reuses the existing K8sLab internal switch and NAT when they are already present.
# Edit $root if the VM files live somewhere other than C:\Labs\k8s-lab.
$ErrorActionPreference = 'Stop'
$sw = 'K8sLab'
$root = 'C:\Labs\k8s-lab'
$iso = Join-Path $root 'iso\ubuntu-24.04.5-live-server-amd64.iso'
$cpSeed = Join-Path $root 'iso\cka-cp-seed.iso'
$w1Seed = Join-Path $root 'iso\cka-w1-seed.iso'
$vmDir = Join-Path $root 'cka-vm'

if (-not (Test-Path $iso)) { throw "Ubuntu ISO not found: $iso" }
if (-not (Test-Path $cpSeed)) { throw "Control-plane seed ISO not found: $cpSeed" }
if (-not (Test-Path $w1Seed)) { throw "Worker seed ISO not found: $w1Seed" }

New-Item -ItemType Directory -Force -Path $vmDir | Out-Null

if (-not (Get-VMSwitch -Name $sw -ErrorAction SilentlyContinue)) {
  New-VMSwitch -Name $sw -SwitchType Internal | Out-Null
}
$ifx = (Get-NetAdapter | Where-Object { $_.Name -eq "vEthernet ($sw)" }).ifIndex
if (-not (Get-NetIPAddress -InterfaceIndex $ifx -IPAddress 192.168.77.1 -ErrorAction SilentlyContinue)) {
  New-NetIPAddress -IPAddress 192.168.77.1 -PrefixLength 24 -InterfaceIndex $ifx | Out-Null
}
if (-not (Get-NetNat -Name K8sLabNAT -ErrorAction SilentlyContinue)) {
  New-NetNat -Name K8sLabNAT -InternalIPInterfaceAddressPrefix 192.168.77.0/24 | Out-Null
}

function Ensure-CkaVm {
  param(
    [string]$Name,
    [string]$Seed
  )
  if (Get-VM -Name $Name -ErrorAction SilentlyContinue) {
    Write-Host "VM $Name already exists. Leaving it unchanged."
    Get-VM -Name $Name | Format-List Name, State, ProcessorCount, MemoryStartup | Out-String
    return
  }
  $vhd = Join-Path $vmDir "$Name.vhdx"
  New-VM -Name $Name -Generation 2 -MemoryStartupBytes 3GB -NewVHDPath $vhd -NewVHDSizeBytes 30GB -SwitchName $sw -Path $vmDir | Out-Null
  Set-VM -Name $Name -ProcessorCount 2 -StaticMemory -AutomaticStartAction Nothing -AutomaticStopAction ShutDown -AutomaticCheckpointsEnabled $false
  Set-VMFirmware -VMName $Name -SecureBootTemplate MicrosoftUEFICertificateAuthority
  Add-VMDvdDrive -VMName $Name -Path $iso
  Add-VMDvdDrive -VMName $Name -Path $Seed
  $dvd = Get-VMDvdDrive -VMName $Name | Where-Object Path -eq $iso
  Set-VMFirmware -VMName $Name -FirstBootDevice $dvd
  Write-Host "Created VM $Name (2 vCPU, 3 GB RAM)."
}

Ensure-CkaVm -Name 'cka-cp' -Seed $cpSeed
Ensure-CkaVm -Name 'cka-w1' -Seed $w1Seed

Write-Host ""
Write-Host "Control plane SSH: 192.168.77.20"
Write-Host "Worker SSH:        192.168.77.21"
Write-Host "Admin login:       ssh -i $root\keys\admin_key labadmin@192.168.77.20"
Write-Host "Practice login:    ssh -i $root\keys\lab_key candidate@192.168.77.20"
Write-Host "After install, wait until each VM is Off, then remove both DVD drives before starting it again."
Write-Host "Snapshot before Day 5: Checkpoint-VM -Name cka-cp,cka-w1 -SnapshotName cka-clean"
Write-Host "Revert: Restore-VMSnapshot -VMName cka-cp,cka-w1 -Name cka-clean"
