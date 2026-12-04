{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:

let
  cfg = config.modules.journald;

in
{
  options.modules.journald = { };

  config = {
    services.journald.settings.Journal = {
      SystemMaxUse = "1G";
      MaxRetentionSec = "1month";
    };
  };
}
