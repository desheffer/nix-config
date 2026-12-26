{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.secrets;

in
{
  options.modules.secrets = {
    enable = lib.mkEnableOption "secrets";
  };

  config = lib.mkIf cfg.enable { secrets.enable = true; };
}
