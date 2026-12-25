{ pkgs }:

{
  inherit (pkgs) detect-it-easy pe-bear capa yara;
  floss = pkgs.flare-floss;
  hayabusa = import ./hayabusa.nix { inherit pkgs; };
}
