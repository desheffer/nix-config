{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.herdr;

  herdr-app-keys = lib.recursiveUpdate (lib.importJSON "${pkgs.herdr-app.src}/defaults/keys.json") {
    global = {
      "alt-down" = "pane.go:down";
      "alt-up" = "pane.go:up";
      "alt-pagedown" = "tab.next";
      "alt-pageup" = "tab.prev";
      "alt-end" = "space.next";
      "alt-home" = "space.prev";
      "ctrl-b c" = "tab.new";
      "ctrl-b ," = "tab.rename";
      "ctrl-b |" = "pane.split:right";
      "ctrl-b shift-\\" = "pane.split:right";
      "ctrl-b -" = "pane.split:down";
      "ctrl-b p" = "app.palette";
      "ctrl-b r" = "mod.open:juhas-tab";
      "ctrl-b x" = "pane.close";
      "ctrl-b z" = "pane.zoom";
    };
    terminal = {
      "ctrl-b ctrl-b" = "send:" + builtins.fromJSON ''"\u0002"'';
      "ctrl-pagedown" = "terminal";
      "ctrl-pageup" = "terminal";
    };
  };

  herdr-app-nvim-panel-mods = {
    files = "nvim-files";
    changes = "nvim-changes";
  };

  herdr-app-nvim-panels =
    node:
    (
      if herdr-app-nvim-panel-mods ? ${node.id or ""} then
        node
        // {
          content = node.content // {
            mod = herdr-app-nvim-panel-mods.${node.id};
          };
        }
      else
        node
    )
    // lib.optionalAttrs (node ? children) { children = map herdr-app-nvim-panels node.children; };

  herdr-app-layout =
    herdr-app-nvim-panels (lib.importJSON "${pkgs.herdr-app.src}/defaults/layouts/main.json")
    // {
      cloned_from = {
        name = "main";
        inherit (pkgs.herdr-app) version;
      };
      link_handlers = [ "nvim-links" ];
    };

  # Open file links in terminals in the tab's nvim. Add the shared open-in-nvim.js that link.js
  # imports.
  herdr-app-nvim-links-mod = pkgs.runCommand "herdr-app-nvim-links-mod" { } ''
    cp -R ${./mods/nvim-links} $out
    chmod -R u+w $out
    cp ${./open-in-nvim.js} $out/open-in-nvim.js
  '';

  # Change the Herdr Files panel so that a click on a file opens it in the tab's nvim.
  herdr-app-nvim-files-mod = pkgs.runCommand "herdr-app-nvim-files-mod" { } ''
    cp -R ${pkgs.herdr-app.src}/defaults/mods/files $out
    chmod -R u+w $out
    patch -d $out -p1 < ${./nvim-files.patch}
    cp ${./open-in-nvim.js} $out/open-in-nvim.js
  '';

  # Change the Herdr Changes panel to a list of files without the diff preview. A click on a file
  # opens it in the tab's nvim, and a Review button opens Juhas in a new tab.
  herdr-app-nvim-changes-mod = pkgs.runCommand "herdr-app-nvim-changes-mod" { } ''
    cp -R ${pkgs.herdr-app.src}/defaults/mods/changes $out
    chmod -R u+w $out
    patch -d $out -p1 < ${./nvim-changes.patch}
    cp ${./open-in-nvim.js} $out/open-in-nvim.js
  '';

  juhas = pkgs.fetchFromGitHub {
    owner = "rgonek";
    repo = "Juhas";
    rev = "be2c16752108a8abb00f6fd83baff14dd95a61bb";
    hash = "sha256-7Up5HFjZoJbZ29ZmVxQXUu8okSFDCdAr3kMZ1Rtt7GU=";
  };

  herdr-app-mods = {
    juhas = "${juhas}/mods/juhas";
    juhas-tab = ./mods/juhas-tab;
    nvim-changes = herdr-app-nvim-changes-mod;
    nvim-files = herdr-app-nvim-files-mod;
    nvim-links = herdr-app-nvim-links-mod;
  };

  herdr-app-settings = pkgs.writeText "herdr-app-settings.json" (
    builtins.toJSON {
      font = "JetBrainsMono Nerd Font Mono";
      font_size = 13;
      sounds.enabled = false;
      theme = "gruvbox-dark";
    }
  );

in
{
  options.modules.herdr = {
    enable = lib.mkOption {
      type = lib.types.bool;
      description = "Whether to enable the Herdr app.";
      default = config.modules.gui.enable;
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      pkgs.herdr-app
      pkgs.herdr-core
    ];

    xdg.configFile."herdr-app/keys.json".text = builtins.toJSON herdr-app-keys;

    xdg.configFile."herdr-app/layouts/personal.json".text = builtins.toJSON herdr-app-layout;

    xdg.configFile."herdr-app/programs.json".text = builtins.toJSON {
      programs = {
        claude.run = [
          "claude"
          "--setting-sources"
          "user"
        ];
        claude-unsandboxed = {
          name = "Claude Code (unsandboxed)";
          icon = "icons/claude.svg";
          tint = false;
          tile = "#1c1d21";
          color = "#ffffff";
          run = [
            "claude"
            "--setting-sources"
            "user"
            "--settings"
            ''{"sandbox":{"enabled":false}}''
          ];
        };
      };
    };

    xdg.configFile."herdr-app/themes/gruvbox-dark.json".text = builtins.toJSON {
      background = "#282828";
      foreground = "#ebdbb2";
      selection = "#665c54";
      cursor = "#ebdbb2";
      ansi = [
        "#282828"
        "#cc241d"
        "#98971a"
        "#d79921"
        "#458588"
        "#b16286"
        "#689d6a"
        "#a89984"
        "#928374"
        "#fb4934"
        "#b8bb26"
        "#fabd2f"
        "#83a598"
        "#d3869b"
        "#8ec07c"
        "#ebdbb2"
      ];
    };

    # Copy the settings, because Herdr writes to settings.json when options change in the app.
    home.activation.herdrAppSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run install -Dm644 ${herdr-app-settings} ${config.xdg.configHome}/herdr-app/settings.json
    '';

    # Copy each mod into a folder of its own, because Herdr writes jsconfig.json and gpui-kit.d.ts
    # there. Remove the other files first, so that files removed from a mod are deleted.
    home.activation.herdrAppMods = lib.hm.dag.entryAfter [ "linkGeneration" ] (
      lib.concatStrings (
        lib.mapAttrsToList (name: source: ''
          modDirectory=${config.xdg.configHome}/herdr-app/mods/${name}
          run mkdir -p "$modDirectory"
          run find "$modDirectory" -mindepth 1 -maxdepth 1 ! -name jsconfig.json ! -name gpui-kit.d.ts -exec rm -rf {} +
          run cp -RL --no-preserve=mode ${source}/. "$modDirectory/"
        '') herdr-app-mods
      )
    );
  };
}
