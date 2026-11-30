"""PyInstaller Runtime Hook for Bulletproof Tcl/Tk 8.6 Discovery on Windows (`packaging/pyi_rth_tcltk.py`).

Author: Arinde Maurice
Executed by the PyInstaller bootloader BEFORE `main.py` or any application imports run.
Guarantees:
1. Resolves `TCL_LIBRARY` and `TK_LIBRARY` dynamically from `sys._MEIPASS` and the executable's
   directory without hardcoding any username or absolute machine path.
2. Verifies that `init.tcl` and `tk.tcl` physically exist inside the selected directories,
   overriding any broken or stale inherited environment variables.
3. Registers the bundled `_internal` / executable directory with Windows DLL search (`os.add_dll_directory`)
   so `tcl86t.dll`, `tk86t.dll`, and `_tkinter.pyd` never collide with external installations.
"""

from __future__ import annotations


def _configure_raina_tcltk() -> None:
    import os
    from pathlib import Path
    import sys

    def _has_file(directory: str | None, filename: str) -> bool:
        if not directory:
            return False
        try:
            return (Path(directory) / filename).is_file()
        except OSError:
            return False

    candidate_roots: list[Path] = []
    meipass = getattr(sys, "_MEIPASS", None)
    if meipass:
        try:
            candidate_roots.append(Path(meipass).resolve())
        except OSError:
            candidate_roots.append(Path(meipass))

    if getattr(sys, "frozen", False):
        try:
            exe_dir = Path(sys.executable).resolve().parent
        except OSError:
            exe_dir = Path(sys.executable).parent
        if exe_dir not in candidate_roots:
            candidate_roots.append(exe_dir)
        internal_dir = exe_dir / "_internal"
        if internal_dir not in candidate_roots:
            candidate_roots.append(internal_dir)
    else:
        for prefix in (getattr(sys, "base_prefix", ""), getattr(sys, "prefix", "")):
            if prefix:
                p = Path(prefix)
                if p not in candidate_roots:
                    candidate_roots.append(p)

    # Ensure bundled DLL directories are prioritized for tcl86t.dll / tk86t.dll
    if sys.platform == "win32":
        for root in candidate_roots:
            for dll_dir in (root, root / "DLLs", root / "bin"):
                try:
                    if (dll_dir / "tcl86t.dll").is_file() or (dll_dir / "_tkinter.pyd").is_file():
                        if hasattr(os, "add_dll_directory"):
                            os.add_dll_directory(str(dll_dir))
                        cur_path = os.environ.get("PATH", "")
                        dll_str = str(dll_dir)
                        if dll_str.lower() not in cur_path.lower():
                            os.environ["PATH"] = dll_str + os.pathsep + cur_path
                except OSError:
                    pass

    tcl_rel_candidates = (
        "_tcl_data",
        os.path.join("lib", "tcl8.6"),
        os.path.join("tcl", "tcl8.6"),
        "tcl8.6",
    )
    tk_rel_candidates = (
        "_tk_data",
        os.path.join("lib", "tk8.6"),
        os.path.join("tcl", "tk8.6"),
        "tk8.6",
    )

    if not _has_file(os.environ.get("TCL_LIBRARY"), "init.tcl") or getattr(sys, "frozen", False):
        for root in candidate_roots:
            found = False
            for rel in tcl_rel_candidates:
                cand = root / rel
                if _has_file(str(cand), "init.tcl"):
                    os.environ["TCL_LIBRARY"] = str(cand)
                    found = True
                    break
            if found:
                break

    if not _has_file(os.environ.get("TK_LIBRARY"), "tk.tcl") or getattr(sys, "frozen", False):
        for root in candidate_roots:
            found = False
            for rel in tk_rel_candidates:
                cand = root / rel
                if _has_file(str(cand), "tk.tcl"):
                    os.environ["TK_LIBRARY"] = str(cand)
                    found = True
                    break
            if found:
                break

    # Point TCLLIBPATH at bundled tcl8 module folder if present (space-separated forward-slash Tcl list)
    for root in candidate_roots:
        for mod_rel in ("tcl8", os.path.join("lib", "tcl8"), os.path.join("tcl", "tcl8")):
            mod_dir = root / mod_rel
            try:
                if mod_dir.is_dir():
                    os.environ["TCLLIBPATH"] = str(mod_dir).replace("\\", "/")
                    return
            except OSError:
                pass


_configure_raina_tcltk()
del _configure_raina_tcltk
