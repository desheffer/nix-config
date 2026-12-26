inputs@{
  nixpkgs,
  home-manager,
  impermanence,
  disko,
  lanzaboote,
  secrets,
  ...
}:

{
  hostname,
  system,
  modules,
  ...
}:

{
  ${hostname} = nixpkgs.lib.nixosSystem {
    specialArgs = {
      flakeInputs = inputs;
    };

    modules = [
      ../modules

      (import ../../pkgs/nixpkgs.nix inputs)

      home-manager.nixosModules.home-manager
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
      }

      impermanence.nixosModules.impermanence

      disko.nixosModules.disko

      lanzaboote.nixosModules.lanzaboote

      secrets.nixosModules.secrets

      {
        networking.hostName = hostname;
        nixpkgs.hostPlatform = system;
      }
    ]
    ++ modules;
  };
}
