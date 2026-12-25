{ pkgs, sogen }:

pkgs.runCommand "malnix-sogen-cli-integration" { } ''
  export HOME="$TMPDIR/home"
  mkdir -p "$HOME"
  ${sogen}/bin/sogen --help
  touch "$out"
''
