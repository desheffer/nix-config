inputs@{
  home-manager,
  nix-index-database,
  ...
}:

{
  hostname,
  system,
  username,
  modules,
  ...
}:

let
  lib = import ../../lib inputs;

in
{
  "${username}@${hostname}" = home-manager.lib.homeManagerConfiguration {
    pkgs = lib.mkPkgs {
      inherit system;
    };

    modules = [
      {
        home = {
          inherit username;

          homeDirectory = if username == "root" then /root else /home/${username};
        };
      }

      ../modules

      nix-index-database.homeModules.nix-index
    ]
    ++ modules;
  };
}
