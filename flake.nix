{
  description = "Malnix: declarative malware analysis environment for Home Manager";

  inputs = {
    # Known Ghidra 12.2 package set. Update deliberately alongside the checks.
    nixpkgs.url = "github:NixOS/nixpkgs/a70507a5bf7d2cf17e49402ec3da4471a4d2867d";
    # Legacy interpreter required by Sogen’s upstream CPython 3.10 wheel.
    nixpkgs-sogen.url = "github:NixOS/nixpkgs/687f05a9184cad4eaf905c48b63649e3a86f5433";
    flare-emu-src = {
      url = "github:JavelinXIX/flare-emu/1d24316e69ce189734c9e7ad2de6df0072f6dc82";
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
        legacyPkgs = inputs.nixpkgs-sogen.legacyPackages.${system};
        flareEmuSrc = inputs.flare-emu-src;
        pinksawtoothSrc = inputs.pinksawtooth-src;
      };
    in
    {
      packages = forSystems (system:
        let p = mkPackages system;
        in {
          default = p.mkGhidra { };
          ghidra = p.mkGhidra { };
          inherit (p) flare-emu pinksawtooth-scripts capa-explorer;
          sogen-python = p.mkSogenPython { };
        } // p.tools);

      # Home Manager consumes only a module, not a second OS configuration.
      homeManagerModules.default = import ./modules/home-manager.nix {
        inherit systems mkPackages;
      };

      lib.mkSogenEmu = system: src: (mkPackages system).mkSogenPython { inherit src; };

      checks = forSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          p = mkPackages system;
        in {
          integration = import ./checks/integration.nix {
            inherit pkgs;
            ghidra = p.mkGhidra { };
          };
          sogen-cli = (import ./checks/sogen.nix { inherit pkgs; inherit (p.tools) sogen; pythonEnv = p.mkSogenPython { }; }).cli;
          sogen-python = (import ./checks/sogen.nix { inherit pkgs; inherit (p.tools) sogen; pythonEnv = p.mkSogenPython { }; }).python;
          tools = import ./checks/tools.nix { inherit pkgs; inherit (p) tools; };
        });

      formatter = forSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);
    };
}
