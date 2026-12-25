{ pkgs, ghidra, capa }:

# Use the exact same capa source as the Python package for both the
# explorer and the rules submodule, keeping all three versions aligned.
pkgs.runCommand "capa-explorer-${capa.version}" {
  nativeBuildInputs = [ pkgs.python3 ];
} ''
  module="$out/lib/ghidra/Ghidra/Extensions/CapaExplorer"
  scripts="$module/ghidra_scripts"
  mkdir -p "$scripts" "$module/capa-rules"
  install -m 644 ${capa.src}/capa/ghidra/plugin/capa_explorer.py "$scripts/"
  cp -r ${capa.src}/rules/. "$module/capa-rules/"
  test -n "$(find "$module/capa-rules" -name '*.yml' -print -quit)"

  # Use version-matched packaged rules by default; preserve the upstream
  # directory picker if no MALNIX_CAPA_RULES environment variable is set.
  python - "$scripts/capa_explorer.py" <<'PY'
import ast
from pathlib import Path
import sys

path = Path(sys.argv[1])
source = path.read_text(encoding="utf-8")
start = source.index('    rules_dir = ""', source.index("def get_capabilities():"))
end = source.index("    if not rules_dir:", start)
old = source[start:end]
replacement = (
    '    import os\n'
    '    rules_dir = os.environ.get("MALNIX_CAPA_RULES", "")\n'
    '    if not rules_dir:\n'
    + "".join("    " + line if line.strip() else line
              for line in old.splitlines(keepends=True))
)
source = source[:start] + replacement + source[end:]
ast.parse(source, filename=str(path))
path.write_text(source, encoding="utf-8")
PY

  touch "$module/Module.manifest" "$module/.dbDirLock"
  cat > "$module/extension.properties" <<EOF
name=CapaExplorer
description=Mandiant capa explorer for PyGhidra
author=Mandiant
createdOn=
version=${ghidra.version}
EOF
  install -m 644 ${capa.src}/LICENSE.txt "$module/LICENSE" 2>/dev/null \
    || install -m 644 ${capa.src}/LICENSE "$module/LICENSE"
''
