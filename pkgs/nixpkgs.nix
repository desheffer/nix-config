{
  nixpkgs-unstable,
  llm-agents,
  neovim-config,
  ...
}:

{
  nixpkgs.config.allowUnfree = true;

  nixpkgs.overlays = [
    (
      final: prev:
      let
        system = final.stdenv.hostPlatform.system;

        pkgs-unstable = import nixpkgs-unstable {
          inherit system;
          config.allowUnfree = true;
        };

      in
      {
        # Example: some-pkg = pkgs-unstable.some.pkg;
        claude-code = llm-agents.packages.${system}.claude-code;
        difit = final.callPackage ./difit.nix { };
        herdr-app = llm-agents.packages.${system}.herdr-app.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ ./herdr-app-keep-space.patch ];
        });
        herdr-core = llm-agents.packages.${system}.herdr-core;
        neovim-config = neovim-config.packages.${system}.default;
      }
    )
  ];
}
