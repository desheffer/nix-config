{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  libgit2,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "herdr-nvim";
  version = "1.4.0";

  src = fetchFromGitHub {
    owner = "ChmaraX";
    repo = "herdr-nvim";
    rev = "v${finalAttrs.version}";
    hash = "sha256-4eRxcgtLqN2F6e0E0USrKikc8wE2BjLNJl2hK/t8wUU=";
  };

  # Makes the Changes panel open and close the tab's nvim as Files does, and gives a tab its Changes
  # panel back when the panel shows again.
  patches = [ ./herdr-nvim-changes-opens-nvim.patch ];

  cargoHash = "sha256-1j8rQdubUs6Jnd2xKNM1KaaNBCE++q3jDT3na/l+QrM=";

  nativeBuildInputs = [ pkg-config ];

  buildInputs = [ libgit2 ];

  doCheck = false;

  postInstall = ''
    cp -R lua plugin herdr-app $out/
  '';

  meta = {
    description = "Neovim sidebar for the Herdr app";
    homepage = "https://github.com/ChmaraX/herdr-nvim";
    license = lib.licenses.mit;
    mainProgram = "herdr-nvim";
  };
})
