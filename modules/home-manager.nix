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
      floss.enable = defaultOn "Install FLARE FLOSS.";
      yara.enable = defaultOn "Install YARA and yarac.";
      sogen.enable = lib.mkEnableOption "the experimental upstream Sogen analyzer CLI";
      sogen-python.enable = lib.mkEnableOption "the experimental Sogen CPython 3.10/PyGhidra runtime";
      sogen-emu = {
        enable = lib.mkEnableOption "the private JavelinXIX/sogen-emu helper";
        source = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "Pinned source checkout of JavelinXIX/sogen-emu (requires repository access).";
        };
      };
      hayabusa.enable = defaultOn "Install Yamato Security Hayabusa with release rules.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [{
      assertion = supported;
      message = "Malnix currently supports x86_64-linux only.";
    } {
      assertion = !cfg.tools.sogen-emu.enable || cfg.tools.sogen-emu.source != null;
      message = "Set programs.malnix.tools.sogen-emu.source to a pinned source checkout.";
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
      ++ lib.optional (cfg.tools.sogen-python.enable || cfg.tools.sogen-emu.enable)
        (packages.mkSogenPython { src = if cfg.tools.sogen-emu.enable then cfg.tools.sogen-emu.source else null; })
    );
  };
}
