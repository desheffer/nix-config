{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.nh;

in
{
  options.modules.nh = {
    enable = lib.mkEnableOption "nh" // {
      default = true;
    };
  };

  config = lib.mkIf cfg.enable {
    programs.nh = {
      enable = true;
      flake = "/home/desheffer/Code/nix-config";
    };
  };
}
