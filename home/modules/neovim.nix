{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.neovim;

in
{
  options.modules.neovim = {
    enable = lib.mkEnableOption "Neovim" // {
      default = true;
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.neovim-config ];
  };
}
