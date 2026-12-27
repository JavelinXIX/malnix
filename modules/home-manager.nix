{ systems, mkPackages }:

{ config, lib, pkgs, ... }:

let
  cfg = config.programs.malnix;
  system = pkgs.stdenv.hostPlatform.system;
  supported = builtins.elem system systems;
  packages = mkPackages system;
  applyWallpaper = pkgs.writeShellApplication {
    name = "malnix-xfce-wallpaper";
    runtimeInputs = [ pkgs.xfce.xfconf pkgs.xorg.xrandr pkgs.gawk pkgs.coreutils ];
    text = builtins.readFile ../scripts/xfce-wallpaper.sh;
  };
  defaultOn = description: lib.mkOption {
    type = lib.types.bool;
    default = true;
    inherit description;
  };
in
{
  options.programs.malnix = {
    enable = lib.mkEnableOption "the Malnix malware analysis environment";
    wallpaper = {
      enable = defaultOn "Install the Malnix wallpaper.";
      xfce.enable = defaultOn "Apply the Malnix wallpaper at Xfce login.";
    };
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
      hayabusa.enable = defaultOn "Install Yamato Security Hayabusa with release rules.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [{
      assertion = supported;
      message = "Malnix currently supports x86_64-linux only.";
    }];

    xdg.dataFile."malnix/wallpaper.png" = lib.mkIf cfg.wallpaper.enable {
      source = ../assets/wallpaper.png;
    };

    xdg.configFile."autostart/malnix-wallpaper.desktop" =
      lib.mkIf (cfg.wallpaper.enable && cfg.wallpaper.xfce.enable) {
        text = ''
          [Desktop Entry]
          Type=Application
          Name=Malnix Wallpaper
          Exec=${applyWallpaper}/bin/malnix-xfce-wallpaper ${../assets/wallpaper.png}
          OnlyShowIn=XFCE;
          Terminal=false
        '';
      };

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
