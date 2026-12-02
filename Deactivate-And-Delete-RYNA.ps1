<#
.SYNOPSIS
    Deactivates and completely removes legacy RYNA installations, autostart scripts, shortcuts, registry entries, and storage from a Windows PC while leaving RAINA 100% intact.
.DESCRIPTION
    Share this script (or Deactivate-And-Delete-RYNA.bat) with any tester or user upgrading from out-of-production RYNA to RAINA v1.0.0.
    Author: Arinde Maurice
#>
param(
    [switch]$Silent
)

$ErrorActionPreference = "SilentlyContinue"

if (-not $Silent) {
    Write-Host "======================================================================" -ForegroundColor Cyan
    Write-Host "  RYNA Deactivation & Complete Removal Tool (Upgrade to RAINA)" -ForegroundColor Cyan
    Write-Host "======================================================================" -ForegroundColor Cyan
}

# 1. Stop running RYNA processes (never touch RAINA)
Get-Process -Name "RYNA" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
    Where-Object { ($_.Name -in @("python.exe", "pythonw.exe")) -and ($_.CommandLine -match "(?i)\\ryna\\|ai\.orchestration\.main|Start-RYNA") } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

Start-Sleep -Milliseconds 700

# 2. Remove RYNA Startup launchers, Desktop shortcuts & Start Menu folder
$shortcutTargets = @(
    (Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Startup\RYNA.vbs"),
    (Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Startup\Start-RYNA.vbs"),
    (Join-Path $env:USERPROFILE "Desktop\RYNA.lnk"),
    (Join-Path $env:USERPROFILE "OneDrive\Desktop\RYNA.lnk"),
    (Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\RYNA")
)
foreach ($item in $shortcutTargets) {
    if (Test-Path -LiteralPath $item) {
        Remove-Item -LiteralPath $item -Recurse -Force -ErrorAction SilentlyContinue
        if (-not $Silent) { Write-Host "[REMOVED] $item" -ForegroundColor Yellow }
    }
}

# 3. Remove RYNA Registry Uninstall & Run entries (never touch RAINA)
$uninstRoot = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall"
if (Test-Path $uninstRoot) {
    Get-ChildItem $uninstRoot -ErrorAction SilentlyContinue | ForEach-Object {
        $p = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
        if ($p.DisplayName -match "RYNA" -and $p.DisplayName -notmatch "RAINA") {
            Remove-Item $_.PSPath -Recurse -Force -ErrorAction SilentlyContinue
            if (-not $Silent) { Write-Host "[REMOVED REGISTRY] $($p.DisplayName)" -ForegroundColor Yellow }
        }
    }
}
$runRoot = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
if (Test-Path $runRoot) {
    Remove-ItemProperty -Path $runRoot -Name "RYNA" -ErrorAction SilentlyContinue
}

# 4. Delete all RYNA installation directories, storage (ryna.db / logs), and temp caches
$storageDirs = @(
    (Join-Path $env:LOCALAPPDATA "RYNA"),
    (Join-Path $env:LOCALAPPDATA "Programs\RYNA"),
    (Join-Path $env:APPDATA "RYNA"),
    (Join-Path $env:TEMP "ryna_pyi_work")
)
foreach ($dir in $storageDirs) {
    if (Test-Path -LiteralPath $dir) {
        Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
        if (-not $Silent) { Write-Host "[DELETED STORAGE] $dir" -ForegroundColor Yellow }
    }
}

if (-not $Silent) {
    Write-Host ""
    Write-Host "[OK] RYNA is completely deactivated and removed. RAINA remains untouched!" -ForegroundColor Green
    Write-Host "Download & install RAINA v1.0.0: https://github.com/arindemaurice/RAINA/releases/tag/v1.0.0" -ForegroundColor Cyan
}
