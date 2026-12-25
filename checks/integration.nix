{ pkgs, ghidra }:

pkgs.runCommand "malnix-integration" { } ''
  export HOME="$TMPDIR/home"
  export XDG_CONFIG_HOME="$HOME/.config"
  export XDG_CACHE_HOME="$HOME/.cache"
  mkdir -p "$HOME"

  ${ghidra}/bin/malnix-python - <<'PY'
import os
from pathlib import Path
import sqlite3

import capa
import flare_emu
import pyghidra
import unicorn

# Validate the actual assembled scripts and the matching capa rules.
extensions = Path(os.environ["NIX_GHIDRAHOME"]) / "Extensions"
pinksaw = extensions / "PinksawtoothScripts" / "ghidra_scripts"
assert (pinksaw / "findcrypt.py").is_file()
assert (pinksaw / "ApplyFlirtSignatures.java").is_file()
assert (extensions / "GhidraLib" / "ghidra_scripts").is_dir()
assert not any("findcrypt" in item.name.lower() for item in extensions.iterdir())
assert (extensions / "CapaExplorer" / "ghidra_scripts" / "capa_explorer.py").is_file()
assert any(Path(os.environ["MALNIX_CAPA_RULES"]).rglob("*.yml"))

with sqlite3.connect((pinksaw / "sc_hashes.db").resolve().as_uri() + "?mode=ro", uri=True) as conn:
    assert conn.execute("SELECT name FROM sqlite_master WHERE name='symbol_hashes'").fetchone()

# Headless JVM startup is sufficient to catch many Java/Python mismatches.
# This does not execute a malware sample.
pyghidra.start()
from ghidra.framework import Application
assert str(Application.getApplicationVersion()) == "12.2"

# Ensure the Nix extension root is actually seen by Ghidra, not merely on disk.
from ghidra.app.script import GhidraScriptUtil
GhidraScriptUtil.acquireBundleHostReference()
try:
    directories = [Path(str(d.getAbsolutePath())) for d in GhidraScriptUtil.getEnabledScriptSourceDirectories()]
    assert any((d / "findcrypt.py").is_file() for d in directories)
    assert any((d / "capa_explorer.py").is_file() for d in directories)
finally:
    GhidraScriptUtil.releaseBundleHostReference()
PY

  touch "$out"
''
