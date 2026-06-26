#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Checks the current WSL2 status and readiness of the system.

.DESCRIPTION
    Reports on:
      - Windows build compatibility
      - Whether WSL features are enabled
      - Installed distributions and their WSL version
      - WSL kernel version
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "SilentlyContinue"

function Write-Section { param($title) Write-Host "`n  ── $title ──" -ForegroundColor Cyan }
function Write-Item    { param($label, $value, $color = "White") Write-Host ("  {0,-35} {1}" -f $label, $value) -ForegroundColor $color }

Write-Host ""
Write-Host "  WSL2 System Check" -ForegroundColor Magenta
Write-Host "  ═══════════════════════════════════════" -ForegroundColor DarkGray

# ── Windows version ───────────────────────────────────────────────────────────
Write-Section "Windows Version"

$build = [int](Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion").CurrentBuild
$edition = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion").ProductName
$compatible = $build -ge 18362

Write-Item "Edition:" $edition
Write-Item "Build number:" $build
if ($compatible) {
    Write-Item "WSL2 compatible:" "YES (build >= 18362)" "Green"
} else {
    Write-Item "WSL2 compatible:" "NO  (build $build < 18362)" "Red"
}

# ── Windows features ──────────────────────────────────────────────────────────
Write-Section "Windows Features"

$wsl  = Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux
$vmp  = Get-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform
$hvp  = Get-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform

$stateColor = { param($s) if ($s -eq "Enabled") { "Green" } else { "Red" } }

Write-Item "Windows Subsystem for Linux:" $wsl.State (& $stateColor $wsl.State)
Write-Item "Virtual Machine Platform:" $vmp.State (& $stateColor $vmp.State)
Write-Item "Hypervisor Platform:" $hvp.State (& $stateColor $hvp.State)

# ── WSL status ────────────────────────────────────────────────────────────────
Write-Section "WSL Status"

try {
    $status = wsl --status 2>&1
    $status | ForEach-Object { Write-Host "  $_" -ForegroundColor Gray }
} catch {
    Write-Host "  WSL command not available or not yet active." -ForegroundColor Yellow
}

# ── Installed distros ─────────────────────────────────────────────────────────
Write-Section "Installed Distributions"

try {
    $distros = wsl --list --verbose 2>&1
    if ($distros) {
        $distros | ForEach-Object { Write-Host "  $_" -ForegroundColor White }
    } else {
        Write-Host "  No distributions installed." -ForegroundColor Yellow
    }
} catch {
    Write-Host "  Could not query distributions." -ForegroundColor Yellow
}

Write-Host ""
