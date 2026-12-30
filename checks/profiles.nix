{ pkgs, full, cli }:

pkgs.runCommand "malnix-profile-integration" { } ''
  export HOME="$TMPDIR/home"
  export QT_QPA_PLATFORM=offscreen
  mkdir -p "$HOME"

  for command in ghidra-analyzeHeadless malnix-pyghidra malnix-python diec capa floss yara hayabusa fakenet uv; do
    test -x ${cli}/bin/"$command"
    test -x ${full}/bin/"$command"
  done
  for command in ghidra die PE-bear; do
    test -x ${full}/bin/"$command"
    test ! -e ${cli}/bin/"$command"
  done
  test ! -e ${full}/bin/sogen
  test ! -e ${cli}/bin/sogen
  test -f ${full}/share/malnix/wallpaper.png
  test -n "$(find -L ${full}/share/applications -name '*.desktop' -print -quit)"
  ${cli}/bin/diec --version
  ${cli}/bin/yara --version
  ${cli}/bin/malnix-python -c 'import pyghidra, flare_emu, capa'
  touch "$out"
''
