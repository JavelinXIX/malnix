{
  description = "Malnix: declarative malware analysis environment for Home Manager";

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
    sogen-dbg-src = {
      url = "github:JavelinXIX/sogen-dbg/10d7b67772e11643061749221e81597ba11f681e";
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
        sogenDbgSrc = inputs.sogen-dbg-src;
      };
    in
    {
      packages = forSystems (system:
        let p = mkPackages system;
        in {
          default = p.mkGhidra { };
          ghidra = p.mkGhidra { };
          inherit (p) flare-emu pinksawtooth-scripts capa-explorer;
        } // p.tools);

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
          sogen-dbg = import ./checks/sogen-dbg.nix {
            inherit pkgs;
            inherit (p.tools) sogen-dbg;
          };
          tools = import ./checks/tools.nix { inherit pkgs; inherit (p) tools; };
        });

      formatter = forSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);
    };
}
