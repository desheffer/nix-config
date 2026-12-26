{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.docker;

in
{
  options.modules.docker = {
    enable = lib.mkEnableOption "Docker";

    enableNvidia = lib.mkEnableOption "nvidia-container-toolkit" // {
      default = config.modules.nvidia.enable;
    };
  };

  config = lib.mkIf cfg.enable {
    virtualisation.docker = {
      enable = true;

      daemon.settings = {
        features = {
          buildkit = true;
        };
        shutdown-timeout = 5;
      };
    };

    hardware.nvidia-container-toolkit.enable = cfg.enableNvidia;

    environment.systemPackages = with pkgs; [ ctop ];

    networking.firewall.allowedTCPPorts = [
      80
      443
    ];

    networking.firewall.interfaces."br-+".allowedTCPPorts = [ 8443 ];
  };
}
