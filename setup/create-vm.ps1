# Creates the Kubernetes practice VM in Hyper-V.
# Run from an elevated PowerShell window, after Hyper-V is enabled and the PC has rebooted.
# Edit $root if you want the VM files somewhere other than C:\Labs\k8s-lab.
$ErrorActionPreference = 'Stop'
$vmName = 'k8s-lab'
$sw = 'K8sLab'
$root = 'C:\Labs\k8s-lab'
$vmDir = Join-Path $root 'vm'
$iso = Join-Path $root 'iso\ubuntu-24.04.5-live-server-amd64.iso'
$seed = Join-Path $root 'iso\seed.iso'

New-Item -ItemType Directory -Force -Path $vmDir | Out-Null
if (-not (Test-Path $iso)) { throw "Ubuntu ISO not found: $iso" }
if (-not (Test-Path $seed)) { throw "Seed ISO not found: $seed" }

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
if (-not (Get-VM -Name $vmName -ErrorAction SilentlyContinue)) {
  New-VM -Name $vmName -Generation 2 -MemoryStartupBytes 6GB -NewVHDPath "$vmDir\$vmName.vhdx" -NewVHDSizeBytes 40GB -SwitchName $sw -Path $vmDir | Out-Null
  Set-VM -Name $vmName -ProcessorCount 4 -StaticMemory -AutomaticStartAction Nothing -AutomaticStopAction ShutDown -AutomaticCheckpointsEnabled $false
  Set-VMFirmware -VMName $vmName -SecureBootTemplate MicrosoftUEFICertificateAuthority
  Add-VMDvdDrive -VMName $vmName -Path $iso
  Add-VMDvdDrive -VMName $vmName -Path $seed
  $dvd = Get-VMDvdDrive -VMName $vmName | Where-Object Path -eq $iso
  Set-VMFirmware -VMName $vmName -FirstBootDevice $dvd
}
Get-VM -Name $vmName | Format-List Name, State, ProcessorCount, MemoryStartup, AutomaticStartAction | Out-String

Write-Host ""
Write-Host "SSH address: 192.168.77.10"
Write-Host "Practice login: ssh -i $root\keys\lab_key candidate@192.168.77.10"
Write-Host "Admin login:    ssh -i $root\keys\admin_key labadmin@192.168.77.10"
Write-Host "Lab files:      $root"
Write-Host "Keys:           $root\keys"
Write-Host "ISOs:           $root\iso"
Write-Host "VM disk:        $vmDir"
Write-Host "Repo:           $((Get-Location).Path)"
