{ pkgs, fakenetSrc, sogenDbgSrc }:

let
  sogen = import ./sogen.nix { inherit pkgs; };
in
{
  inherit sogen;
  inherit (pkgs) detect-it-easy pe-bear capa yara uv;
  fakenet-ng = import ./fakenet-ng.nix { inherit pkgs; src = fakenetSrc; };
  floss = pkgs.flare-floss;
  sogen-dbg = import ./sogen-dbg.nix {
    inherit pkgs sogen;
    src = sogenDbgSrc;
  };
  hayabusa = import ./hayabusa.nix { inherit pkgs; };
}
