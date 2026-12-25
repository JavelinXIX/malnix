{ pkgs, tools }:

pkgs.runCommand "malnix-tools-integration" { } ''
  export HOME="$TMPDIR/home"
  export XDG_CONFIG_HOME="$HOME/.config"
  export XDG_CACHE_HOME="$HOME/.cache"
  export QT_QPA_PLATFORM=offscreen
  mkdir -p "$HOME"

  # GUI executables are present; full interaction requires a desktop session.
  test -x ${tools.detect-it-easy}/bin/die
  test -x ${tools.detect-it-easy}/bin/diec
  test -x ${tools.pe-bear}/bin/PE-bear

  # Smoke-test the standalone CLIs from the actual Nix packages.
  ${tools.detect-it-easy}/bin/diec --version
  ${tools.capa}/bin/capa --version
  ${tools.floss}/bin/floss --version
  ${tools.yara}/bin/yara --version
  ${tools.hayabusa}/bin/hayabusa --version
  ${tools.hayabusa}/bin/hayabusa list-profiles

  # Exercise the genuine YARA scanner on a harmless fixture.
  printf '%s\n' 'MALNIX_TEST_MARKER' > sample.txt
  cat > sample.yar <<'EOF'
rule MalnixSmokeTest {
    strings:
        $marker = "MALNIX_TEST_MARKER"
    condition:
        $marker
}
EOF
  ${tools.yara}/bin/yara sample.yar sample.txt | grep -F 'MalnixSmokeTest sample.txt'

  touch "$out"
''
