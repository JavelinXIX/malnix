{
  description = "Malnix: reproducible malware analysis toolkit for Linux";

  inputs = {
    # Known Ghidra 12.2 package set. Update deliberately alongside the checks.
    nixpkgs.url = "github:NixOS/nixpkgs/a70507a5bf7d2cf17e49402ec3da4471a4d2867d";
    flare-emu-src = {
      url = "github:JavelinXIX/flare-emu/1d24316e69ce189734c9e7ad2de6df0072f6dc82";
      flake = false;
    };
    fakenet-src = {
      url = "github:mandiant/flare-fakenet-ng/82c01b00f8da2f29fc4ae77c6f5546bb26dd8904";
      flake = false;
    };
    pinksawtooth-src = {
      url = "github:pinksawtooth/ghidra_scripts/bd381fbe57509a2498101dc4d6a236b2b159fa46";
      flake = false;
    };
  };

  outputs = inputs@{ self, nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" ];
      forSystems = nixpkgs.lib.genAttrs systems;
      mkPackages = system: import ./packages {
        pkgs = nixpkgs.legacyPackages.${system};
        fakenetSrc = inputs.fakenet-src;
        flareEmuSrc = inputs.flare-emu-src;
        pinksawtoothSrc = inputs.pinksawtooth-src;
      };
    in
    {
      packages = forSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          p = mkPackages system;
          ghidra = p.mkGhidra { };
        in p.tools // {
          inherit ghidra;
          inherit (p) flare-emu pinksawtooth-scripts capa-explorer;
        } // import ./profiles { inherit pkgs ghidra; packages = p; });

      # Preserve the previous default 'nix run' behavior while default
      # 'nix profile install' now installs the full toolkit.
      apps = forSystems (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.ghidra}/bin/ghidra";
          meta.description = "Launch Malnix Ghidra";
        };
      });

      nixosModules.default = import ./modules/nixos.nix {
        inherit systems;
        packages = self.packages;
      };

      # Home Manager consumes only a module, not a second OS configuration.
      homeManagerModules.default = import ./modules/home-manager.nix {
        inherit systems mkPackages;
      };

      checks = forSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          p = mkPackages system;
        in {
          integration = import ./checks/integration.nix {
            inherit pkgs;
            ghidra = p.mkGhidra { };
          };
          sogen-cli = import ./checks/sogen.nix { inherit pkgs; inherit (p.tools) sogen; };
          tools = import ./checks/tools.nix { inherit pkgs; inherit (p) tools; };
          profiles = import ./checks/profiles.nix {
            inherit pkgs;
            inherit (self.packages.${system}) full cli;
          };
        });

      formatter = forSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);
    };
}
