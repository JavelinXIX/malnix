{ pkgs }:

{
  inherit (pkgs) detect-it-easy pe-bear capa yara;
  floss = pkgs.flare-floss;
  sogen = import ./sogen.nix { inherit pkgs; };
  hayabusa = import ./hayabusa.nix { inherit pkgs; };
}
