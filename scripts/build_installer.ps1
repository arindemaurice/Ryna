$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Push-Location $Root
try {
    function Resolve-VerifiedTclTkPython {
        $candidates = @()
        if ($env:LOCALAPPDATA) {
            $candidates += Join-Path $env:LOCALAPPDATA "Programs\Python\Python313\python.exe"
        }
        $cmdPy = Get-Command python -ErrorAction SilentlyContinue
        if ($cmdPy) { $candidates += $cmdPy.Source }
        if ($env:ProgramFiles) {
            $candidates += Join-Path $env:ProgramFiles "Python313\python.exe"
        }
        foreach ($py in ($candidates | Select-Object -Unique)) {
            if (-not $py -or -not (Test-Path $py)) { continue }
            $probe = & $py -c "import sys, pathlib, _tkinter, PyInstaller; bp=pathlib.Path(sys.base_prefix); ok=(bp/'tcl'/'tcl8.6'/'init.tcl').is_file() and (bp/'tcl'/'tk8.6'/'tk.tcl').is_file(); print('OK|' + str(bp) if ok else 'NO')" 2>$null
            if ($LASTEXITCODE -eq 0 -and $probe -like "OK|*") {
                return @{ PythonExe = $py; BasePrefix = ($probe -split "\|", 2)[1].Trim() }
            }
        }
        throw "No Python 3.x installation found with complete Tcl/Tk 8.6 (init.tcl + tk.tcl) and PyInstaller."
    }

    $pyInfo = Resolve-VerifiedTclTkPython
    $pyExe  = $pyInfo.PythonExe
    $pyBase = $pyInfo.BasePrefix
    Write-Host "=== Using verified Python + Tcl/Tk: $pyExe (base=$pyBase) ===" -ForegroundColor Cyan

    Write-Host "=== [1/5] Generating / Verifying Arinde Maurice Code Signing Certificate ===" -ForegroundColor Cyan
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Root "packaging\create_certificate.ps1") -TrustLocally
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "=== [2/5] Building Standalone RYNA.exe from Hardened RYNA.spec ===" -ForegroundColor Cyan
    $workDir = Join-Path $env:TEMP "ryna_pyi_work"
    Remove-Item (Join-Path $Root "dist\RYNA") -Recurse -Force -ErrorAction SilentlyContinue
    & $pyExe -m PyInstaller --noconfirm --clean --workpath $workDir (Join-Path $Root "RYNA.spec")
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    $distDir = Join-Path $Root "dist\RYNA"
    $rynaExe = Join-Path $distDir "RYNA.exe"
    if (-not (Test-Path $rynaExe)) { throw "Expected RYNA.exe was not built at $rynaExe" }

    # Mirror canonical lib\tcl8.6 and lib\tk8.6 beside RYNA.exe so even C-level Tcl fallback resolves init.tcl
    New-Item -ItemType Directory -Force "$distDir\lib\tcl8.6", "$distDir\lib\tk8.6" | Out-Null
    Copy-Item "$pyBase\tcl\tcl8.6\*" "$distDir\lib\tcl8.6\" -Recurse -Force
    Copy-Item "$pyBase\tcl\tk8.6\*"  "$distDir\lib\tk8.6\"  -Recurse -Force
    if (Test-Path "$pyBase\tcl\tcl8") {
        New-Item -ItemType Directory -Force "$distDir\lib\tcl8" | Out-Null
        Copy-Item "$pyBase\tcl\tcl8\*" "$distDir\lib\tcl8\" -Recurse -Force
    }

    foreach ($req in @(
        "$distDir\_internal\_tcl_data\init.tcl",
        "$distDir\_internal\_tk_data\tk.tcl",
        "$distDir\lib\tcl8.6\init.tcl",
        "$distDir\lib\tk8.6\tk.tcl",
        "$distDir\_internal\tcl86t.dll",
        "$distDir\_internal\tk86t.dll",
        "$distDir\_internal\_tkinter.pyd"
    )) {
        if (-not (Test-Path $req)) { throw "Missing required bundled Tcl/Tk asset: $req" }
    }

    Write-Host "=== [3/5] Bundling Offline faster-whisper tiny.en Speech Model ===" -ForegroundColor Cyan
    $hfSnap = Join-Path $env:USERPROFILE ".cache\huggingface\hub\models--Systran--faster-whisper-tiny.en\snapshots"
    if (Test-Path $hfSnap) {
        $snapDir = Get-ChildItem -Path $hfSnap -Directory | Select-Object -First 1
        if ($snapDir) {
            $modelDest = Join-Path $distDir "_internal\models\faster-whisper-tiny.en"
            New-Item -ItemType Directory -Force -Path $modelDest | Out-Null
            Get-ChildItem -Path $snapDir.FullName -File | ForEach-Object {
                Copy-Item -Path $_.FullName -Destination (Join-Path $modelDest $_.Name) -Force
            }
        }
    }

    Write-Host "=== [4/5] Signing RYNA.exe with Arinde Maurice Certificate ===" -ForegroundColor Cyan
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Root "packaging\create_certificate.ps1") -SignFiles @($rynaExe)
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "=== [5/5] Compiling & Signing RYNA-Setup-1.0.0.exe (Inno Setup 6) ===" -ForegroundColor Cyan
    $iscc = @(
        (Get-Command iscc -ErrorAction SilentlyContinue | ForEach-Object { $_.Source }),
        "C:\Program Files (x86)\Inno Setup 6\ISCC.exe",
        "C:\Program Files\Inno Setup 6\ISCC.exe",
        (Join-Path $env:LOCALAPPDATA "Programs\Inno Setup 6\ISCC.exe")
    ) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
    if (-not $iscc) { throw "Inno Setup 6 (ISCC.exe) not found." }

    & $iscc (Join-Path $Root "packaging\ryna_installer.iss")
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    $setupExe = Join-Path $Root "dist\RYNA-Setup-1.0.0.exe"
    Start-Sleep -Seconds 2
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Root "packaging\create_certificate.ps1") -SignFiles @($setupExe)
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "=== BUILD & SIGNING COMPLETE: $rynaExe ===" -ForegroundColor Green
} finally { Pop-Location }
