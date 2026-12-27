{ pkgs, sogen-dbg }:

pkgs.runCommand "malnix-sogen-dbg-integration" { nativeBuildInputs = [ pkgs.python3 ]; } ''
  export HOME="$TMPDIR/home"
  export QT_QPA_PLATFORM=offscreen
  mkdir -p "$HOME"

  test -x ${sogen-dbg}/bin/sogen-dbg
  test -x ${sogen-dbg}/bin/sogen-dbg-cli
  test -f ${sogen-dbg}/share/applications/sogen-dbg.desktop
  ${sogen-dbg}/bin/sogen-dbg --help
  ${sogen-dbg}/bin/sogen-dbg-cli --describe > schema.json
  python - <<'PY'
import json
with open("schema.json") as schema:
    data = json.load(schema)
assert data["protocol_version"] == 1
assert {"breakpoint_add", "apis", "run"}.issubset(
    {item["op"] for item in data["operations"]}
)
PY
  touch "$out"
''
