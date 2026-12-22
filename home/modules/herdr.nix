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
      "ctrl-b c" = "tab.new";
      "ctrl-b ," = "tab.rename";
      "ctrl-b |" = "pane.split:right";
      "ctrl-b shift-\\" = "pane.split:right";
      "ctrl-b -" = "pane.split:down";
      "ctrl-b p" = "app.palette";
      "ctrl-b x" = "pane.close";
      "ctrl-b z" = "pane.zoom";
    };
    terminal = {
      "ctrl-b ctrl-b" = "send:" + builtins.fromJSON ''"\u0002"'';
      "ctrl-pagedown" = "terminal";
      "ctrl-pageup" = "terminal";
    };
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
      default = config.modules.claude.enable;
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.herdr-app ];

    xdg.configFile."herdr-app/keys.json".text = builtins.toJSON herdr-app-keys;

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

    home.activation.herdrAppSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run install -Dm644 ${herdr-app-settings} ${config.xdg.configHome}/herdr-app/settings.json
    '';
  };
}
