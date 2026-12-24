inputs@{
  nixpkgs,
  nixpkgs-unstable,
  llm-agents,
  neovim-config,
  ...
}:

{
  system,
  permittedInsecurePackages ? [ ],
  allowInsecurePredicate ? null,
  ...
}:

let
  pkgs = import nixpkgs { inherit system config overlays; };

  pkgs-unstable = import nixpkgs-unstable { inherit system config; };

  config = {
    inherit permittedInsecurePackages allowInsecurePredicate;

    allowUnfree = true;
  };

  overlays = [
    (final: prev: {
      # Example: some-pkg = pkgs-unstable.some.pkg;
      claude-code = llm-agents.packages.${system}.claude-code;
      difit = final.callPackage ./difit.nix { };
      herdr-app = llm-agents.packages.${system}.herdr-app.overrideAttrs (old: {
        # Keeps a space open with a new shell tab when its last pane or tab closes.
        patches = (old.patches or [ ]) ++ [ ./herdr-app-keep-space.patch ];
      });
      herdr-core = llm-agents.packages.${system}.herdr-core;
      neovim-config = neovim-config.packages.${system}.default;
    })
  ];

in
pkgs
