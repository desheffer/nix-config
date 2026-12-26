inputs@{
  nixpkgs,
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

{
  "${username}@${hostname}" = home-manager.lib.homeManagerConfiguration {
    pkgs = nixpkgs.legacyPackages.${system};

    modules = [
      {
        home = {
          inherit username;

          homeDirectory = if username == "root" then /root else /home/${username};
        };
      }

      ../modules

      (import ../../pkgs/nixpkgs.nix inputs)

      nix-index-database.homeModules.nix-index
    ]
    ++ modules;
  };
}
