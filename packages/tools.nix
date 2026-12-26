{ pkgs, fakenetSrc }:

{
  inherit (pkgs) detect-it-easy pe-bear capa yara uv;
  fakenet-ng = import ./fakenet-ng.nix { inherit pkgs; src = fakenetSrc; };
  floss = pkgs.flare-floss;
  sogen = import ./sogen.nix { inherit pkgs; };
  hayabusa = import ./hayabusa.nix { inherit pkgs; };
}
