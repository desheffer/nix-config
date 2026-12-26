inputs@{ nixpkgs, ... }:

let
  lib = import ../../lib inputs;

in
lib.mergeAttrs [
  (lib.mkHomeManagerConfiguration rec {
    hostname = system;
    system = "x86_64-linux";
    username = "root";
    modules = [ { home.stateVersion = "21.11"; } ];
  })

  (lib.mkHomeManagerConfiguration rec {
    hostname = system;
    system = "x86_64-linux";
    username = "desheffer";
    modules = [ { home.stateVersion = "21.11"; } ];
  })
]
