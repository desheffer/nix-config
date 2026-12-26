{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.music;

in
{
  options.modules.music = {
    enable = lib.mkEnableOption "music applications" // {
      default = config.modules.gui.enable;
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      spotify
      pear-desktop
    ];
  };
}
