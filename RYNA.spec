# -*- mode: python ; coding: utf-8 -*-
"""Hardened Standalone PyInstaller Specification for RYNA (`RYNA.spec`).

Author: Arinde Maurice
Zero hardcoded user paths; bundles Tcl/Tk 8.6 in both `_tcl_data`/`_tk_data` and `lib/tcl8.6`/`lib/tk8.6`.
"""

import os
from pathlib import Path
import sys
from PyInstaller.utils.hooks import collect_all

root = os.path.abspath(SPECPATH)
base_prefix = Path(getattr(sys, "base_prefix", sys.prefix)).resolve()
tcl_root = base_prefix / "tcl"
dlls_root = base_prefix / "DLLs"

tcl86_dir = tcl_root / "tcl8.6"
tk86_dir = tcl_root / "tk8.6"
if not (tcl86_dir / "init.tcl").is_file():
    raise SystemExit(f"FATAL: Missing Tcl 8.6 init.tcl at {tcl86_dir / 'init.tcl'}")
if not (tk86_dir / "tk.tcl").is_file():
    raise SystemExit(f"FATAL: Missing Tk 8.6 tk.tcl at {tk86_dir / 'tk.tcl'}")

datas = [
    (os.path.join(root, "app", "desktop", "assets"), "app/desktop/assets"),
    (str(tcl86_dir), "_tcl_data"),
    (str(tk86_dir), "_tk_data"),
    (str(tcl86_dir), "lib/tcl8.6"),
    (str(tk86_dir), "lib/tk8.6"),
]
for extra_tcl_sub in ("tcl8", "dde1.4", "reg1.3"):
    sub_path = tcl_root / extra_tcl_sub
    if sub_path.is_dir():
        datas.append((str(sub_path), extra_tcl_sub))
        datas.append((str(sub_path), f"lib/{extra_tcl_sub}"))

binaries = []
for dll_name in ("tcl86t.dll", "tk86t.dll", "_tkinter.pyd", "zlib1.dll", "libffi-8.dll"):
    dll_path = dlls_root / dll_name
    if dll_path.is_file():
        binaries.append((str(dll_path), "."))

hiddenimports = [
    "_tkinter",
    "PIL._tkinter_finder",
    "tkinter",
    "tkinter.ttk",
    "tkinter.colorchooser",
    "tkinter.filedialog",
    "tkinter.messagebox",
    "app.desktop.tcltk_runtime",
    "app.desktop.settings_panel",
    "app.desktop.phone_bridge",
    "app.desktop.autostart",
    "computer.system_manager",
]

for pkg in ("faster_whisper", "ctranslate2", "tokenizers", "sounddevice", "pystray", "mss"):
    try:
        tmp_ret = collect_all(pkg)
        datas += tmp_ret[0]
        binaries += tmp_ret[1]
        hiddenimports += tmp_ret[2]
    except Exception:
        pass

icon_file = os.path.join(root, "app", "desktop", "assets", "ryna_icon.ico")
rthook_tcltk = os.path.join(root, "packaging", "pyi_rth_tcltk.py")

a = Analysis(
    [os.path.join(root, "ai", "orchestration", "main.py")],
    pathex=[root],
    binaries=binaries,
    datas=datas,
    hiddenimports=hiddenimports,
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[rthook_tcltk],
    excludes=[],
    noarchive=False,
    optimize=0,
)
pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    [],
    exclude_binaries=True,
    name="RYNA",
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
    console=False,
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
    version=os.path.join(root, "packaging", "ryna_version_info.txt"),
    icon=[icon_file] if os.path.isfile(icon_file) else None,
)
coll = COLLECT(
    exe,
    a.binaries,
    a.datas,
    strip=False,
    upx=True,
    upx_exclude=["tcl86t.dll", "tk86t.dll", "_tkinter.pyd", "python313.dll", "python3.dll"],
    name="RYNA",
)
