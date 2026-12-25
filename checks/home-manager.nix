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
  disabled = mkConfig { programs.malnix.ghidra.enable = false; };
  hasMalnix = config: builtins.any
    (p: pkgs.lib.hasPrefix "malnix-ghidra-" p.name)
    config.config.home.packages;
in
assert hasMalnix enabled;
assert !(hasMalnix disabled);
{
  enabled = enabled.activationPackage.drvPath;
  disabled = disabled.activationPackage.drvPath;
}
