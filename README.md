# install-and-allow-wsl2

A set of PowerShell scripts to **install, enable, check, and remove WSL2** on Windows 10/11 — including enabling the required Windows features if they are disabled.

---

## Background

This project was built for a work environment where WSL2 was disabled by default across the tenant as part of the organisation's security standards. Certain groups — such as developers and engineers — had a legitimate need for WSL2, so it was approved and enabled selectively for those groups only. Rather than walking each user through the manual setup, these scripts were created to handle the full process automatically: enabling the required Windows features that were blocked by policy, installing the WSL2 kernel, and setting up a Linux distribution in one go.

If you are in a similar situation — managing a Windows tenant where WSL2 is off by default and only specific groups are permitted to use it — these scripts can help streamline the rollout for approved users.

---

## Scripts

| Script | Description |
|---|---|
| `Install-WSL2.ps1` | Main installer — enables features, installs kernel, sets WSL2 as default, installs a distro |
| `Check-WSL2.ps1` | Diagnostic tool — reports on feature state, distros, and compatibility |
| `Uninstall-WSL2.ps1` | Removes WSL features and optionally wipes all distribution data |

---

## Requirements

- Windows 10 version 1903 or later (build 18362+), or Windows 11
- PowerShell 5.1 or later
- **Must be run as Administrator**
- Internet connection (for kernel update and distro download)

---

## Quick Start

Open PowerShell **as Administrator**, then run:

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
.\Install-WSL2.ps1
```

Restart when prompted. After reboot, your Linux distribution will be ready.

---

## Usage

### Install WSL2 (Ubuntu by default)

```powershell
.\Install-WSL2.ps1
```

### Install WSL2 with a specific distro

```powershell
.\Install-WSL2.ps1 -Distro Debian
.\Install-WSL2.ps1 -Distro "kali-linux"
.\Install-WSL2.ps1 -Distro "openSUSE-42"
```

### Enable WSL2 features only (no distro)

```powershell
.\Install-WSL2.ps1 -SkipDistro
```

### Force re-run all steps

```powershell
.\Install-WSL2.ps1 -Force
```

---

### Check WSL2 Status

Run at any time to see a full diagnostic report:

```powershell
.\Check-WSL2.ps1
```

Sample output:

```
  ── Windows Version ──
  Edition:                            Windows 11 Pro
  Build number:                       22631
  WSL2 compatible:                    YES (build >= 18362)

  ── Windows Features ──
  Windows Subsystem for Linux:        Enabled
  Virtual Machine Platform:           Enabled
  Hypervisor Platform:                Enabled

  ── WSL Status ──
  ...
```

---

### Uninstall WSL2

Disable WSL features only (keeps distro data):

```powershell
.\Uninstall-WSL2.ps1
```

Disable features **and** permanently delete all distro data:

```powershell
.\Uninstall-WSL2.ps1 -RemoveDistros
```

> **Warning:** `-RemoveDistros` is irreversible. All Linux files and data will be lost.

---

## What the installer does

1. Checks Windows build compatibility (must be 18362+)
2. Enables **Windows Subsystem for Linux** Windows feature
3. Enables **Virtual Machine Platform** Windows feature
4. Updates or installs the **WSL2 Linux kernel** via `wsl --update` (falls back to MSI download)
5. Sets **WSL2 as the default version** (`wsl --set-default-version 2`)
6. Installs the chosen **Linux distribution** (default: Ubuntu)
7. Prompts to restart the computer

---

## Execution Policy

If you get a script execution error, run this first to allow local scripts:

```powershell
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
```

Or to allow just for the current session:

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
```

---

## Supported Distros

Any distro available via `wsl --install -d <name>`. Common options:

- `Ubuntu` (default)
- `Debian`
- `kali-linux`
- `openSUSE-Leap-15.5`
- `SLES-15-SP5`
- `Ubuntu-22.04`
- `Ubuntu-20.04`
- `OracleLinux_9_1`

To see the full list on your machine:

```powershell
wsl --list --online
```

---

## Troubleshooting

**"Virtual Machine Platform" fails to enable**
- Make sure Hyper-V / virtualization is enabled in your BIOS/UEFI settings.

**`wsl --update` fails**
- The script will automatically fall back to downloading the kernel MSI from Microsoft.

**Distro install fails**
- You can install any distro manually from the [Microsoft Store](https://aka.ms/wslstore) after running the script.

**WSL2 still not working after reboot**
- Run `.\Check-WSL2.ps1` to diagnose which step needs attention.

---

## License

MIT — see [LICENSE](LICENSE).
