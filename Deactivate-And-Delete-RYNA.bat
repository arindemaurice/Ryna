@echo off
title RYNA Deactivation ^& Total Removal Tool (Upgrade to RAINA)
color 0B
echo ============================================================================
echo   RYNA - OFFICIAL DEACTIVATION ^& COMPLETE REMOVAL UTILITY
echo   Author: Arinde Maurice  ^|  Replacement: RAINA (github.com/arindemaurice/RAINA)
echo ============================================================================
echo.
echo This tool will safely:
echo   [1] Stop any running RYNA background/desktop processes
echo   [2] Remove RYNA from Windows Startup, Desktop, Start Menu ^& Registry
echo   [3] Delete all RYNA local application files, temp caches ^& RYNA storage
echo   [4] Leave RAINA 100%% intact (if already installed on this PC)
echo.

REM 1. Stop running RYNA.exe and any python/pythonw process running legacy RYNA
echo [1/4] Stopping active RYNA processes...
taskkill /F /IM RYNA.exe /T >nul 2>&1
powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -Command ^
  "Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { ($_.Name -in @('python.exe','pythonw.exe')) -and ($_.CommandLine -match '(?i)\\ryna\\|ai\.orchestration\.main|Start-RYNA') } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"

timeout /t 1 /nobreak >nul

REM 2. Remove Startup launchers, Desktop shortcuts, Start Menu folders & Registry keys
echo [2/4] Removing RYNA autostart scripts, shortcuts ^& registry entries...
if exist "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\RYNA.vbs" del /F /Q "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\RYNA.vbs" >nul 2>&1
if exist "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\Start-RYNA.vbs" del /F /Q "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\Start-RYNA.vbs" >nul 2>&1
if exist "%USERPROFILE%\Desktop\RYNA.lnk" del /F /Q "%USERPROFILE%\Desktop\RYNA.lnk" >nul 2>&1
if exist "%USERPROFILE%\OneDrive\Desktop\RYNA.lnk" del /F /Q "%USERPROFILE%\OneDrive\Desktop\RYNA.lnk" >nul 2>&1
if exist "%APPDATA%\Microsoft\Windows\Start Menu\Programs\RYNA" rmdir /S /Q "%APPDATA%\Microsoft\Windows\Start Menu\Programs\RYNA" >nul 2>&1

powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -Command ^
  "$u='HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall'; if (Test-Path $u) { Get-ChildItem $u -ErrorAction SilentlyContinue | ForEach-Object { $p=Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue; if ($p.DisplayName -match 'RYNA' -and $p.DisplayName -notmatch 'RAINA') { Remove-Item $_.PSPath -Recurse -Force -ErrorAction SilentlyContinue } } }; $r='HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'; if (Test-Path $r) { Remove-ItemProperty -Path $r -Name 'RYNA' -ErrorAction SilentlyContinue }"

REM 3. Delete RYNA installation folder, local storage (ryna.db / logs), and temp build caches
echo [3/4] Deleting RYNA application files, logs ^& local storage...
if exist "%LOCALAPPDATA%\RYNA" rmdir /S /Q "%LOCALAPPDATA%\RYNA" >nul 2>&1
if exist "%LOCALAPPDATA%\Programs\RYNA" rmdir /S /Q "%LOCALAPPDATA%\Programs\RYNA" >nul 2>&1
if exist "%APPDATA%\RYNA" rmdir /S /Q "%APPDATA%\RYNA" >nul 2>&1
if exist "%TEMP%\ryna_pyi_work" rmdir /S /Q "%TEMP%\ryna_pyi_work" >nul 2>&1

REM Double-check via PowerShell in case any read-only file attribute was set
powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -Command ^
  "foreach ($d in @(\"$env:LOCALAPPDATA\RYNA\", \"$env:LOCALAPPDATA\Programs\RYNA\", \"$env:APPDATA\RYNA\", \"$env:TEMP\ryna_pyi_work\")) { if (Test-Path $d) { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue } }"

REM 4. Final Verification
echo [4/4] Verifying removal...
if exist "%LOCALAPPDATA%\RYNA" (
    echo [WARN] Some files in %LOCALAPPDATA%\RYNA were locked. Reboot Windows once and re-run this file.
) else (
    echo [OK] RYNA has been 100%% deactivated and deleted from this computer!
)
echo.
echo ============================================================================
echo   NEXT STEP: Install RAINA v1.0.0 (Official Replacement):
echo   https://github.com/arindemaurice/RAINA/releases/tag/v1.0.0
echo ============================================================================
echo.
if /I not "%~1"=="--silent" pause
