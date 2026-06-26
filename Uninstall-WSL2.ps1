#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Removes WSL2 features and optionally all installed distributions.

.PARAMETER RemoveDistros
    Also unregister and delete all installed WSL distributions. DATA WILL BE LOST.

.EXAMPLE
    .\Uninstall-WSL2.ps1
    Disables WSL Windows features only.

.EXAMPLE
    .\Uninstall-WSL2.ps1 -RemoveDistros
    Disables features AND wipes all distro data.
#>

[CmdletBinding()]
param(
    [switch]$RemoveDistros
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Step { param($msg) Write-Host "`n[>] $msg" -ForegroundColor Cyan }
function Write-OK   { param($msg) Write-Host "    [OK] $msg" -ForegroundColor Green }
function Write-Warn { param($msg) Write-Host "    [!]  $msg" -ForegroundColor Yellow }
function Write-Fail { param($msg) Write-Host "    [X]  $msg" -ForegroundColor Red }

Write-Host ""
Write-Host "  ╔══════════════════════════════════════╗" -ForegroundColor Red
Write-Host "  ║        WSL2 Uninstaller               ║" -ForegroundColor Red
Write-Host "  ╚══════════════════════════════════════╝" -ForegroundColor Red
Write-Host ""

if ($RemoveDistros) {
    Write-Warn "WARNING: -RemoveDistros will permanently delete all WSL distribution data!"
    $confirm = Read-Host "  Type 'DELETE' to confirm"
    if ($confirm -ne "DELETE") {
        Write-Host "  Aborted." -ForegroundColor Yellow
        exit 0
    }

    Write-Step "Removing all WSL distributions"
    try {
        $distros = (wsl --list --quiet 2>&1) | Where-Object { $_ -and $_.Trim() -ne "" }
        foreach ($d in $distros) {
            $name = $d.Trim() -replace "\x00", ""  # strip null chars from wsl output
            if ($name) {
                Write-Warn "Unregistering: $name"
                wsl --unregister $name 2>&1 | Out-Null
                Write-OK "Removed $name"
            }
        }
    } catch {
        Write-Fail "Error removing distributions: $_"
    }
}

Write-Step "Disabling Virtual Machine Platform"
try {
    Disable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -NoRestart | Out-Null
    Write-OK "Virtual Machine Platform disabled."
} catch {
    Write-Warn "Could not disable Virtual Machine Platform: $_"
}

Write-Step "Disabling Windows Subsystem for Linux"
try {
    Disable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -NoRestart | Out-Null
    Write-OK "WSL feature disabled."
} catch {
    Write-Warn "Could not disable WSL feature: $_"
}

Write-Host ""
Write-Host "  Done. Restart your computer to complete the removal." -ForegroundColor Green
Write-Host ""

$reboot = Read-Host "  Restart now? [Y/N]"
if ($reboot -match "^[Yy]$") {
    Restart-Computer -Force
}
