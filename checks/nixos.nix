# Evaluate the optional NixOS module without building or activating an OS.
let
  toolkit = builtins.getFlake (toString ../.);
  system = "x86_64-linux";
  mkConfig = extra: toolkit.inputs.nixpkgs.lib.nixosSystem {
    inherit system;
    modules = [
      toolkit.nixosModules.default
      { system.stateVersion = "26.11"; }
      extra
    ];
  };
  disabled = mkConfig { };
  full = mkConfig { programs.malnix.enable = true; };
  cli = mkConfig {
    programs.malnix = { enable = true; profile = "cli"; };
  };
  hasProfile = c: name: builtins.any
    (p: (p.outPath or null) == toolkit.packages.${system}.${name}.outPath)
    c.config.environment.systemPackages;
in
assert !(hasProfile disabled "full");
assert !(hasProfile disabled "cli");
assert hasProfile full "full";
assert !(hasProfile full "cli");
assert hasProfile cli "cli";
assert !(hasProfile cli "full");
true
