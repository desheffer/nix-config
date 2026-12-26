{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.gui;

in
{
  options.modules.gui = {
    enable = lib.mkEnableOption "extra GUI applications" // {
      default = config.modules.gnome.enable;
    };
  };
}
