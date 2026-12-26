{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.cli;

in
{
  options.modules.cli = {
    enable = lib.mkEnableOption "extra CLI applications";
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      awscli2
      gh
      gnumake
      jq
      k9s
      kubectl
      python3
      ripgrep
      s-tui
      yq-go
    ];

    home.file = {
      ".rgignore" = {
        text = ''
          !.*
          .git
        '';
      };
    };
  };
}
