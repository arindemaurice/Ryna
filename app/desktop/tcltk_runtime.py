"""Runtime Tcl/Tk 8.6 path resolver for RYNA (`app/desktop/tcltk_runtime.py`).

Author: Arinde Maurice
Configures and validates TCL_LIBRARY, TK_LIBRARY, TCLLIBPATH, and Windows DLL search directories
BEFORE any module imports `tkinter` or `_tkinter`.
"""

from __future__ import annotations

import os
from pathlib import Path
import sys

_DLL_HANDLES: list[object] = []


def ensure_tcltk_runtime() -> dict[str, str]:
    is_frozen = bool(getattr(sys, "frozen", False))

    def _valid(dir_path: str | None, marker: str) -> bool:
        if not dir_path:
            return False
        try:
            return (Path(dir_path) / marker).is_file()
        except OSError:
            return False

    roots: list[Path] = []
    if is_frozen:
        meipass = getattr(sys, "_MEIPASS", None)
        if meipass:
            roots.append(Path(meipass))
        exe_dir = Path(sys.executable).resolve().parent
        for cand_root in (exe_dir, exe_dir / "_internal"):
            if cand_root not in roots:
                roots.append(cand_root)
    else:
        for prefix in (getattr(sys, "base_prefix", ""), getattr(sys, "prefix", "")):
            if prefix:
                p = Path(prefix)
                if p not in roots:
                    roots.append(p)

    if sys.platform == "win32":
        for root in roots:
            for dll_dir in (root, root / "DLLs", root / "bin"):
                try:
                    if (dll_dir / "tcl86t.dll").is_file() or (dll_dir / "_tkinter.pyd").is_file():
                        if hasattr(os, "add_dll_directory"):
                            _DLL_HANDLES.append(os.add_dll_directory(str(dll_dir)))
                        cur_path = os.environ.get("PATH", "")
                        dll_str = str(dll_dir)
                        if dll_str.lower() not in cur_path.lower():
                            os.environ["PATH"] = dll_str + os.pathsep + cur_path
                except OSError:
                    pass

    tcl_subdirs = ("_tcl_data", os.path.join("lib", "tcl8.6"), os.path.join("tcl", "tcl8.6"), "tcl8.6")
    tk_subdirs = ("_tk_data", os.path.join("lib", "tk8.6"), os.path.join("tcl", "tk8.6"), "tk8.6")

    if is_frozen or not _valid(os.environ.get("TCL_LIBRARY"), "init.tcl"):
        for root in roots:
            hit = next((root / sub for sub in tcl_subdirs if _valid(str(root / sub), "init.tcl")), None)
            if hit is not None:
                os.environ["TCL_LIBRARY"] = str(hit)
                break

    if is_frozen or not _valid(os.environ.get("TK_LIBRARY"), "tk.tcl"):
        for root in roots:
            hit = next((root / sub for sub in tk_subdirs if _valid(str(root / sub), "tk.tcl")), None)
            if hit is not None:
                os.environ["TK_LIBRARY"] = str(hit)
                break

    for root in roots:
        for mod_sub in ("tcl8", os.path.join("lib", "tcl8"), os.path.join("tcl", "tcl8")):
            mod_dir = root / mod_sub
            try:
                if mod_dir.is_dir():
                    os.environ["TCLLIBPATH"] = str(mod_dir).replace("\\", "/")
                    break
            except OSError:
                pass
        else:
            continue
        break

    return {
        "TCL_LIBRARY": os.environ.get("TCL_LIBRARY", ""),
        "TK_LIBRARY": os.environ.get("TK_LIBRARY", ""),
    }
