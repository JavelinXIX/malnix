{ pkgs, ghidra, src }:

# Install a script-only Ghidra module. This lets withExtensions add the
# scripts to Ghidra's module roots without rewriting user preferences.
pkgs.runCommand "pinksawtooth-ghidra-scripts-bd381fb" {
  nativeBuildInputs = [ pkgs.unzip pkgs.python3 ];
} ''
  module="$out/lib/ghidra/Ghidra/Extensions/PinksawtoothScripts"
  mkdir -p "$module/ghidra_scripts" "$module/utilities"
  scripts="$module/ghidra_scripts"

  for script in ApplySig.py ApplyFlirtSignatures.java findcrypt.py \
      shellcode_hash_search.py struct_typer.py consts.py; do
    install -m 644 "${src}/$script" "$scripts/$script"
  done
  install -m 644 ${src}/make_sc_hash_db.py "$module/utilities/"
  install -m 644 ${src}/LICENSE "$module/LICENSE"

  # The database must be next to shellcode_hash_search.py.
  unzip -j ${src}/sc_hashes.zip sc_hashes.db -d "$scripts"
  test -s "$scripts/sc_hashes.db"

  # Explicitly select CPython for scripts that upstream documents as
  # PyGhidra-compatible and which import JPype.
  for script in ApplySig.py findcrypt.py shellcode_hash_search.py; do
    if ! grep -q '^# @runtime' "$scripts/$script"; then
      sed -i '1i# @runtime PyGhidra' "$scripts/$script"
    fi
  done

  touch "$module/Module.manifest" "$module/.dbDirLock"
  cat > "$module/extension.properties" <<EOF
name=PinksawtoothScripts
description=Reverse engineering and malware analysis scripts from pinksawtooth
author=pinksawtooth
createdOn=
version=${ghidra.version}
EOF

  # Syntax check only; Ghidra APIs are available at runtime.
  python - "$scripts" <<'PY'
import ast
from pathlib import Path
import sys

for path in Path(sys.argv[1]).glob("*.py"):
    ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
PY
''
