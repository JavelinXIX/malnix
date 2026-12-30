{ systems, packages }:

{ config, lib, pkgs, ... }:

let
  cfg = config.programs.malnix;
  system = pkgs.stdenv.hostPlatform.system;
  supported = builtins.elem system systems;
in
{
  options.programs.malnix = {
    enable = lib.mkEnableOption "the Malnix malware analysis toolkit";
    profile = lib.mkOption {
      type = lib.types.enum [ "cli" "full" ];
      default = "full";
      description = "Install the CLI or full desktop toolkit system-wide. No services, capabilities, or desktop settings are changed.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [{
      assertion = supported;
      message = "malnix supports x86_64-linux only.";
    }];
    environment.systemPackages = lib.optionals supported [ packages.${system}.${cfg.profile} ];
  };
}
