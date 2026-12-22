{
  config,
  lib,
  pkgs,
  ...
}:

{
  home.stateVersion = lib.mkForce "21.11";

  imports = [
    ./chrome.nix
    ./claude.nix
    ./cli.nix
    ./communication.nix
    ./git.nix
    ./ghostty.nix
    ./gnome.nix
    ./gui.nix
    ./herdr.nix
    ./home.nix
    ./libreoffice.nix
    ./music.nix
    ./neovim.nix
    ./nh.nix
    ./tmux.nix
    ./zsh.nix
  ];
}
