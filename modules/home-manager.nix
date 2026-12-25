{ systems, mkPackages }:

{ config, lib, pkgs, ... }:

let
  cfg = config.programs.malnix;
  system = pkgs.stdenv.hostPlatform.system;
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
  };

  config = lib.mkIf cfg.enable {
    assertions = [{
      assertion = builtins.elem system systems;
      message = "Malnix v0.1 supports x86_64-linux only.";
    }];

    home.packages = lib.optionals (cfg.ghidra.enable && builtins.elem system systems) [
      ((mkPackages system).mkGhidra {
        enableGhidralib = cfg.ghidra.ghidralib.enable;
        enableFlareEmu = cfg.ghidra.flare-emu.enable;
        enableCapaExplorer = cfg.ghidra.capa-explorer.enable;
        enablePinksawtoothScripts = cfg.ghidra.pinksawtooth-scripts.enable;
      })
    ];
  };
}
