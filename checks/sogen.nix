{ pkgs, sogen, pythonEnv }:

pkgs.runCommand "malnix-sogen-integration" { } ''
  export HOME="$TMPDIR/home"
  mkdir -p "$HOME"
  ${sogen}/bin/sogen --help
  ${pythonEnv}/bin/malnix-sogen-python - <<'PY'
import sys
import sogen, jpype, pyghidra
assert sys.version_info[:2] == (3, 10)
assert jpype.__version__ == "1.5.2"
pyghidra.start()
assert jpype.isJVMStarted()
PY
  touch "$out"
''
