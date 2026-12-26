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
    enable = lib.mkOption {
      type = lib.types.bool;
      description = "Whether to enable the Sunshine game streaming host.";
      default = false;
    };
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
