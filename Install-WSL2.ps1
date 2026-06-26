#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Installs and enables WSL2 on Windows 10/11.

.DESCRIPTION
    This script automates the full WSL2 setup process:
      - Checks Windows version compatibility
      - Enables the Windows Subsystem for Linux feature
      - Enables the Virtual Machine Platform feature
      - Downloads and installs the WSL2 Linux kernel update
      - Sets WSL2 as the default version
      - Optionally installs a Linux distribution

.PARAMETER Distro
    The Linux distribution to install after setup. Default: Ubuntu.
    Use 'none' to skip distro installation.

.PARAMETER SkipDistro
    Skip installing a Linux distribution entirely.

.PARAMETER Force
    Re-run all steps even if WSL is already partially configured.

.EXAMPLE
    .\Install-WSL2.ps1
    Run with defaults — enables features and installs Ubuntu.

.EXAMPLE
    .\Install-WSL2.ps1 -Distro Debian
    Install Debian instead of Ubuntu.

.EXAMPLE
    .\Install-WSL2.ps1 -SkipDistro
    Enable WSL2 features only, no distro installed.
#>

[CmdletBinding()]
param(
    [string]$Distro = "Ubuntu",
    [switch]$SkipDistro,
    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ── Colours ──────────────────────────────────────────────────────────────────
function Write-Step   { param($msg) Write-Host "`n[>] $msg" -ForegroundColor Cyan }
function Write-OK     { param($msg) Write-Host "    [OK] $msg" -ForegroundColor Green }
function Write-Warn   { param($msg) Write-Host "    [!]  $msg" -ForegroundColor Yellow }
function Write-Fail   { param($msg) Write-Host "    [X]  $msg" -ForegroundColor Red }

# ── Banner ────────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "  ╔══════════════════════════════════════╗" -ForegroundColor Magenta
Write-Host "  ║       WSL2 Installer & Enabler       ║" -ForegroundColor Magenta
Write-Host "  ╚══════════════════════════════════════╝" -ForegroundColor Magenta
Write-Host ""

# ── 1. Windows version check ──────────────────────────────────────────────────
Write-Step "Checking Windows version compatibility"

$os = [System.Environment]::OSVersion.Version
$buildStr = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion").CurrentBuild
$build = [int]$buildStr

if ($os.Major -lt 10) {
    Write-Fail "WSL2 requires Windows 10 version 1903 or later (build 18362+)."
    exit 1
}

if ($build -lt 18362) {
    Write-Fail "Your Windows build ($build) is too old. WSL2 needs build 18362 or higher."
    Write-Warn "Run Windows Update to upgrade, then re-run this script."
    exit 1
}

Write-OK "Windows build $build — compatible."

# ── 2. Enable Windows Subsystem for Linux ─────────────────────────────────────
Write-Step "Enabling 'Windows Subsystem for Linux' feature"

$wslFeature = Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux

if ($wslFeature.State -eq "Enabled" -and -not $Force) {
    Write-OK "Feature already enabled — skipping."
} else {
    try {
        Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -NoRestart -ErrorAction Stop | Out-Null
        Write-OK "Feature enabled successfully."
    } catch {
        Write-Fail "Failed to enable WSL feature: $_"
        exit 1
    }
}

# ── 3. Enable Virtual Machine Platform ───────────────────────────────────────
Write-Step "Enabling 'Virtual Machine Platform' feature"

$vmFeature = Get-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform

if ($vmFeature.State -eq "Enabled" -and -not $Force) {
    Write-OK "Feature already enabled — skipping."
} else {
    try {
        Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -NoRestart -ErrorAction Stop | Out-Null
        Write-OK "Feature enabled successfully."
    } catch {
        Write-Fail "Failed to enable Virtual Machine Platform: $_"
        exit 1
    }
}

# ── 4. WSL2 kernel update ─────────────────────────────────────────────────────
Write-Step "Checking for WSL2 Linux kernel"

$kernelInstalled = $false
try {
    $wslVersion = wsl --status 2>&1
    if ($wslVersion -match "Kernel version") { $kernelInstalled = $true }
} catch { }

# Also treat 'wsl --update' as the install path on modern Windows
if (-not $kernelInstalled -or $Force) {
    Write-Warn "Installing/updating WSL2 kernel via 'wsl --update'..."
    try {
        wsl --update 2>&1 | ForEach-Object { Write-Host "    $_" }
        Write-OK "Kernel update complete."
    } catch {
        # Fallback: download the MSI manually
        Write-Warn "'wsl --update' failed — falling back to manual kernel download."
        $kernelUrl = "https://wslstorestorage.blob.core.windows.net/wslblob/wsl_update_x64.msi"
        $kernelMsi = "$env:TEMP\wsl_update_x64.msi"

        Write-Warn "Downloading kernel MSI..."
        Invoke-WebRequest -Uri $kernelUrl -OutFile $kernelMsi -UseBasicParsing
        Write-Warn "Installing kernel MSI..."
        Start-Process msiexec.exe -ArgumentList "/i `"$kernelMsi`" /quiet /norestart" -Wait
        Remove-Item $kernelMsi -Force
        Write-OK "Kernel installed via MSI."
    }
} else {
    Write-OK "WSL2 kernel already present."
}

# ── 5. Set WSL2 as default ────────────────────────────────────────────────────
Write-Step "Setting WSL2 as the default version"

try {
    wsl --set-default-version 2 2>&1 | Out-Null
    Write-OK "Default WSL version set to 2."
} catch {
    Write-Fail "Could not set default WSL version: $_"
    exit 1
}

# ── 6. Install Linux distro ───────────────────────────────────────────────────
if (-not $SkipDistro) {
    Write-Step "Installing Linux distribution: $Distro"

    $installed = wsl --list --quiet 2>&1
    $alreadyInstalled = $installed -match $Distro

    if ($alreadyInstalled -and -not $Force) {
        Write-OK "$Distro is already installed."
    } else {
        try {
            wsl --install -d $Distro 2>&1 | ForEach-Object { Write-Host "    $_" }
            Write-OK "$Distro installed successfully."
        } catch {
            Write-Fail "Failed to install $Distro`: $_"
            Write-Warn "You can install a distro manually from the Microsoft Store."
        }
    }
} else {
    Write-Warn "Skipping distro installation (-SkipDistro specified)."
}

# ── 7. Summary ────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "  ╔══════════════════════════════════════╗" -ForegroundColor Green
Write-Host "  ║           Setup Complete!            ║" -ForegroundColor Green
Write-Host "  ╚══════════════════════════════════════╝" -ForegroundColor Green
Write-Host ""
Write-Host "  Next steps:" -ForegroundColor White
Write-Host "    1. Restart your computer to complete feature activation." -ForegroundColor Gray
Write-Host "    2. After reboot, open your distro from the Start menu." -ForegroundColor Gray
Write-Host "    3. Set up your Linux username and password when prompted." -ForegroundColor Gray
Write-Host ""
Write-Host "  Useful commands:" -ForegroundColor White
Write-Host "    wsl --list --verbose      Show installed distros and WSL version" -ForegroundColor Gray
Write-Host "    wsl --status              Show WSL configuration" -ForegroundColor Gray
Write-Host "    wsl --set-version <d> 2   Upgrade an existing distro to WSL2" -ForegroundColor Gray
Write-Host ""

$reboot = Read-Host "  Restart now? [Y/N]"
if ($reboot -match "^[Yy]$") {
    Write-Host "  Restarting in 10 seconds... (Ctrl+C to cancel)" -ForegroundColor Yellow
    Start-Sleep -Seconds 10
    Restart-Computer -Force
}
