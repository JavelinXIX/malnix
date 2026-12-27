# Evaluate against the real Home Manager release, using the same pinned
# Nixpkgs as Malnix. This is a CI-only dependency, not a runtime input.
let
  malnix = builtins.getFlake (toString ../.);
  hm = builtins.getFlake "github:nix-community/home-manager/9119e111003c5f7bacaf5c51e554f93d8c32f1f1";
  pkgs = malnix.inputs.nixpkgs.legacyPackages.x86_64-linux;
  mkConfig = extra: hm.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [
      malnix.homeManagerModules.default
      {
        home.username = "test";
        home.homeDirectory = "/home/test";
        home.stateVersion = "26.11";
        programs.malnix.enable = true;
      }
      extra
    ];
  };
  enabled = mkConfig { };
  names = [ "detect-it-easy" "pe-bear" "capa" "floss" "yara" "hayabusa" "fakenet-ng" "uv" ];
  optional = [ "sogen" ];
  withSogen = mkConfig {
    programs.malnix.tools = pkgs.lib.genAttrs optional (_: { enable = true; });
  };
  disabled = mkConfig {
    programs.malnix.ghidra.enable = false;
    programs.malnix.tools = pkgs.lib.genAttrs names (_: { enable = false; });
  };
  withoutWallpaper = mkConfig {
    programs.malnix.wallpaper.enable = false;
  };
  withoutXfceWallpaper = mkConfig {
    programs.malnix.wallpaper.xfce.enable = false;
  };
  wallpaperPath = "malnix/wallpaper.png";
  autostartPath = "autostart/malnix-wallpaper.desktop";
  hasWallpaper = config: builtins.hasAttr wallpaperPath config.config.xdg.dataFile;
  hasAutostart = config: builtins.hasAttr autostartPath config.config.xdg.configFile;
  hasTool = config: name: builtins.any
    (p: (p.outPath or null) == malnix.packages.x86_64-linux.${name}.outPath)
    config.config.home.packages;
  hasMalnix = config: builtins.any
    (p: pkgs.lib.hasPrefix "malnix-ghidra-" p.name)
    config.config.home.packages;
in
assert hasWallpaper enabled;
assert hasAutostart enabled;
assert pkgs.lib.hasInfix "OnlyShowIn=XFCE;" enabled.config.xdg.configFile.${autostartPath}.text;
assert !(hasWallpaper withoutWallpaper);
assert !(hasAutostart withoutWallpaper);
assert hasWallpaper withoutXfceWallpaper;
assert !(hasAutostart withoutXfceWallpaper);
assert hasMalnix enabled;
assert !(hasMalnix disabled);
assert builtins.all (hasTool enabled) names;
assert !(builtins.any (hasTool disabled) names);
assert !(builtins.any (hasTool enabled) optional);
assert builtins.all (hasTool withSogen) optional;
{
  enabled = enabled.activationPackage.drvPath;
  disabled = disabled.activationPackage.drvPath;
}
