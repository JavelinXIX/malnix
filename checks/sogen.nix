{ pkgs, sogen, pythonEnv }:
{
  cli = pkgs.runCommand "malnix-sogen-cli-integration" { } ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
    ${sogen}/bin/sogen --help
    touch "$out"
  '';
  python = pkgs.runCommand "malnix-sogen-python-integration" { } ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
    ${pythonEnv}/bin/malnix-sogen-python - <<'PY'
import sys
import sogen, jpype, pyghidra
assert sys.version_info[:2] == (3, 10)
assert jpype.__version__ == "1.5.2"
pyghidra.start()
assert jpype.isJVMStarted()
PY
    touch "$out"
  '';
}
