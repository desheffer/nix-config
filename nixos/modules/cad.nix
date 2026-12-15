{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.cad;

in
{
  options.modules.cad = {
    enable = lib.mkOption {
      type = lib.types.bool;
      description = "Whether to enable CAD tools.";
      default = false;
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      (
        let
          name = "BambuStudio";
          pname = "bambu-studio";
          version = "02.09.02.65";
          releaseTag = "02.09.02.65";
          timestamp = "20261208142859";

          src = fetchurl {
            url = "https://github.com/bambulab/BambuStudio/releases/download/v${releaseTag}/BambuStudio_ubuntu24.04-v${version}-${timestamp}.AppImage";
            sha256 = "sha256-epT+1ehRFX3W7BiHenZX3W1kByhMWSc20xRFVe1bwEw=";
          };

          appimageContents = appimageTools.extract { inherit pname version src; };

        in
        appimageTools.wrapType2 {
          inherit
            name
            pname
            version
            src
            ;

          profile = ''
            export SSL_CERT_FILE="${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
            export GIO_MODULE_DIR="${pkgs.glib-networking}/lib/gio/modules/"
            export WEBKIT_DISABLE_DMABUF_RENDERER=1
          '';

          extraPkgs = pkgs: [
            cacert
            glib
            glib-networking
            gst_all_1.gst-plugins-bad
            gst_all_1.gst-plugins-base
            gst_all_1.gst-plugins-good
            webkitgtk_4_1
          ];

          extraInstallCommands = ''
            install -m 444 -D ${appimageContents}/BambuStudio.desktop \
              $out/share/applications/BambuStudio.desktop

            for size in 32 128 192; do
              square=$(printf "%sx%s" $size $size)
              install -m 444 -D ${appimageContents}/usr/share/icons/hicolor/$square/apps/BambuStudio.png \
                $out/share/icons/hicolor/$square/apps/BambuStudio.png
            done

            substituteInPlace $out/share/applications/BambuStudio.desktop \
              --replace-fail "Exec=AppRun" "Exec=bambu-studio"
          '';
        }
      )
    ];
  };
}
