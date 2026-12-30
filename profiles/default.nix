{ pkgs, packages, ghidra }:

let
  # Some CLI tools use GUI-linked libraries upstream. Expose only the
  # headless launchers; do not pretend the dependency closure is GUI-free.
  headless = pkgs.runCommand "malnix-ghidra-headless" { } ''
    mkdir -p "$out/bin"
    for command in ghidra-analyzeHeadless malnix-pyghidra malnix-python; do
      test -x ${ghidra}/bin/"$command"
      ln -s ${ghidra}/bin/"$command" "$out/bin/$command"
    done
  '';
  diec = pkgs.runCommand "malnix-diec" {
    meta.mainProgram = "diec";
  } ''
    mkdir -p "$out/bin"
    test -x ${packages.tools.detect-it-easy}/bin/diec
    ln -s ${packages.tools.detect-it-easy}/bin/diec "$out/bin/diec"
  '';
  artwork = pkgs.runCommand "malnix-artwork" { } ''
    install -Dm644 ${../assets/wallpaper.png} "$out/share/malnix/wallpaper.png"
    install -Dm644 ${../assets/logo.png} "$out/share/malnix/logo.png"
  '';
  common = builtins.attrValues (removeAttrs packages.tools [
    "detect-it-easy" "pe-bear" "sogen"
  ]);
  links = [ "/bin" "/sbin" "/share/malnix" ];
  full = pkgs.buildEnv {
    name = "malnix-full";
    paths = common ++ [ ghidra packages.tools.detect-it-easy packages.tools.pe-bear artwork ];
    pathsToLink = links ++ [ "/share/applications" "/share/icons" "/share/pixmaps" ];
  };
  cli = pkgs.buildEnv {
    name = "malnix-cli";
    paths = common ++ [ headless diec ];
    pathsToLink = links;
  };
in
{
  inherit full cli diec;
  ghidra-headless = headless;
  default = full;
}
