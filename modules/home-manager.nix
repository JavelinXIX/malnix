{ systems, mkPackages }:

{ config, lib, pkgs, ... }:

let
  cfg = config.programs.malnix;
  system = pkgs.stdenv.hostPlatform.system;
  supported = builtins.elem system systems;
  packages = mkPackages system;
  defaultOn = description: lib.mkOption {
    type = lib.types.bool;
    default = true;
    inherit description;
  };
in
{
  options.programs.malnix = {
    enable = lib.mkEnableOption "the Malnix malware analysis environment";
    ghidra = {
      enable = defaultOn "Install the Malnix PyGhidra-enabled Ghidra package.";
      ghidralib.enable = defaultOn "Install the Nixpkgs GhidraLib scripts.";
      flare-emu.enable = defaultOn "Install the JavelinXIX fork of flare-emu.";
      capa-explorer.enable = defaultOn "Install official capa explorer and matching rules.";
      pinksawtooth-scripts.enable = defaultOn "Install pinksawtooth's scripts, including its FindCrypt.";
    };
    tools = {
      detect-it-easy.enable = defaultOn "Install Detect It Easy (GUI and CLI).";
      pe-bear.enable = defaultOn "Install PE-bear.";
      capa.enable = defaultOn "Install the standalone capa CLI.";
      fakenet-ng.enable = defaultOn "Install Mandiant FakeNet-NG for isolated network analysis.";
      floss.enable = defaultOn "Install FLARE FLOSS.";
      uv.enable = defaultOn "Install uv and uvx for per-project Python analysis environments.";
      yara.enable = defaultOn "Install YARA and yarac.";
      sogen.enable = lib.mkEnableOption "the experimental upstream Sogen analyzer CLI";
      sogen-dbg.enable = lib.mkEnableOption "the experimental Sogen debugger (GUI and JSONL CLI, with bundled native analyzer)";
      hayabusa.enable = defaultOn "Install Yamato Security Hayabusa with release rules.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [{
      assertion = supported;
      message = "Malnix currently supports x86_64-linux only.";
    }];

    home.packages = lib.optionals supported (
      lib.optional cfg.ghidra.enable (packages.mkGhidra {
        enableGhidralib = cfg.ghidra.ghidralib.enable;
        enableFlareEmu = cfg.ghidra.flare-emu.enable;
        enableCapaExplorer = cfg.ghidra.capa-explorer.enable;
        enablePinksawtoothScripts = cfg.ghidra.pinksawtooth-scripts.enable;
      })
      ++ lib.concatMap (name:
        lib.optional cfg.tools.${name}.enable packages.tools.${name}
      ) (builtins.attrNames packages.tools)
    );
  };
}
