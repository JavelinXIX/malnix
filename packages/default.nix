{ pkgs, legacyPkgs, flareEmuSrc, pinksawtoothSrc }:

let
  inherit (pkgs) lib;
  ghidra = pkgs.ghidra;
  python = pkgs.python3;
  py = pkgs.python3Packages;

  flare-emu = import ./flare-emu.nix {
    python3Packages = py;
    src = flareEmuSrc;
  };

  pinksawtooth-scripts = import ./pinksawtooth-scripts.nix {
    inherit pkgs ghidra;
    src = pinksawtoothSrc;
  };

  capa-explorer = import ./capa-explorer.nix {
    inherit pkgs ghidra;
    capa = py.flare-capa;
  };

  mkGhidra = {
    enableGhidralib ? true,
    enableFlareEmu ? true,
    enableCapaExplorer ? true,
    enablePinksawtoothScripts ? true,
  }:
    let
      enabledExtensions = exts:
        lib.optional enableGhidralib exts.ghidralib
        ++ lib.optional enablePinksawtoothScripts pinksawtooth-scripts
        ++ lib.optional enableCapaExplorer capa-explorer;

      # Do not install exts.findcrypt: the only FindCrypt is the
      # pinksawtooth findcrypt.py script.
      extended =
        if enableGhidralib || enablePinksawtoothScripts || enableCapaExplorer
        then ghidra.withExtensions enabledExtensions
        else ghidra;

      pythonEnv = python.withPackages (p:
        [ p.pyghidra ]
        ++ lib.optional enableFlareEmu flare-emu
        ++ lib.optional enableCapaExplorer p.flare-capa
        ++ lib.optional enablePinksawtoothScripts p.pefile
      );

      javaHome = pkgs.openjdk25.home or "${pkgs.openjdk25}/lib/openjdk";

      # withExtensions normally wraps ghidraRun and analyzeHeadless only.
      # PyGhidra starts Java from Python, so supply both the full Ghidra
      # installation and the additional Nix extension root explicitly.
      wrapperArgs = lib.escapeShellArgs (
        [
          "--set" "GHIDRA_INSTALL_DIR" "${ghidra}/lib/ghidra"
          "--set" "NIX_GHIDRAHOME" "${extended}/lib/ghidra/Ghidra"
          "--set" "JAVA_HOME_OVERRIDE" javaHome
          "--prefix" "PATH" ":" "${lib.makeBinPath [ pkgs.openjdk25 ]}"
        ]
        ++ lib.optionals enableCapaExplorer [
          "--set-default" "MALNIX_CAPA_RULES" "${capa-explorer}/lib/ghidra/Ghidra/Extensions/CapaExplorer/capa-rules"
        ]
      );
    in
    pkgs.symlinkJoin {
      name = "malnix-ghidra-${ghidra.version}";
      paths = [ extended ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        rm "$out/bin/ghidra"
        makeWrapper ${pythonEnv}/bin/python "$out/bin/ghidra" \
          ${wrapperArgs} --add-flags "-m pyghidra --gui"
        makeWrapper ${pythonEnv}/bin/python "$out/bin/malnix-pyghidra" \
          ${wrapperArgs} --add-flags "-m pyghidra"
        makeWrapper ${pythonEnv}/bin/python "$out/bin/malnix-python" \
          ${wrapperArgs}
      '';
      meta = ghidra.meta // {
        description = "Ghidra with Malnix scripts and a shared PyGhidra environment";
        mainProgram = "ghidra";
      };
    };
in
{
  inherit mkGhidra flare-emu pinksawtooth-scripts capa-explorer;
  mkSogenPython = import ./sogen-python.nix { inherit pkgs legacyPkgs ghidra; };
  tools = import ./tools.nix { inherit pkgs; };
}
