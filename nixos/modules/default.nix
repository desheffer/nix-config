{
  config,
  lib,
  pkgs,
  ...
}:

{
  system.stateVersion = lib.mkForce "21.11";

  imports = [
    ./boot.nix
    ./cad.nix
    ./cli.nix
    ./disko.nix
    ./docker.nix
    ./fileSystems.nix
    ./fonts.nix
    ./gnome.nix
    ./gui.nix
    ./hardware.nix
    ./journald.nix
    ./locale.nix
    ./networkmanager.nix
    ./nix.nix
    ./nvidia.nix
    ./printing.nix
    ./secrets.nix
    ./ssh.nix
    ./steam.nix
    ./sudo.nix
    ./sunshine.nix
    ./ups.nix
    ./users.nix
    ./zram.nix
  ];
}
