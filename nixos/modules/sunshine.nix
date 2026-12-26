{
  config,
  lib,
  ...
}:

let
  cfg = config.modules.sunshine;

in
{
  options.modules.sunshine = {
    enable = lib.mkEnableOption "the Sunshine game streaming host";
  };

  config = lib.mkIf cfg.enable {
    services.sunshine = {
      enable = true;
      autoStart = true;
      capSysAdmin = true;
      openFirewall = true;
    };
  };
}
