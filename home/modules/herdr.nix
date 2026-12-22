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

  juhas = pkgs.fetchFromGitHub {
    owner = "rgonek";
    repo = "Juhas";
    rev = "be2c16752108a8abb00f6fd83baff14dd95a61bb";
    hash = "sha256-7Up5HFjZoJbZ29ZmVxQXUu8okSFDCdAr3kMZ1Rtt7GU=";
  };

  # Opens Juhas in a new tab for the focused tab's folder. The new tab has no terminal, so Juhas
  # gets the folder and the source tab, where it looks for the agent to send comments to.
  herdr-app-juhas-tab = pkgs.linkFarm "herdr-app-juhas-tab" {
    "mod.json" = pkgs.writeText "mod.json" (
      builtins.toJSON {
        place = "none";
        title = "Juhas tab";
        palette = [
          {
            title = "Review changes";
            command = "mod.open";
            args.name = "juhas-tab";
            words = "review diff";
          }
        ];
      }
    );
    "main.js" = pkgs.writeText "main.js" ''
      import { View, div } from "gpui-kit";
      import { checking, closeOverlay, focused, panes, props, run, spaces } from "herdr";

      export default class JuhasTab extends View {
        init() {
          if (checking()) return;
          closeOverlay(props().overlay);
          const focus = focused();
          const space = spaces().find((candidate) => candidate.id === focus?.space);
          const terminal = panes().find((pane) => pane.tab === focus?.tab && pane.cwd);
          const folder = focus?.cwd ?? terminal?.cwd ?? space?.folder;
          const machine = space?.machine ?? null;
          const spaceId = focus?.space ?? null;
          const tabId = focus?.tab ?? null;
          run("tab.new", {
            name: folder ? `Review · ''${folder.split("/").at(-1)}` : "Review",
            mod: "juhas",
            props: {
              folder,
              machine,
              reviewContext: {
                key: JSON.stringify([spaceId, tabId, machine, folder]),
                spaceId,
                tabId,
                machine,
                folder,
              },
            },
          });
        }

        render() {
          return div();
        }
      }
    '';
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

    home.activation.herdrAppJuhas = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      juhasDirectory=${config.xdg.configHome}/herdr-app/mods/juhas
      run mkdir -p "$juhasDirectory"
      run find "$juhasDirectory" -mindepth 1 -maxdepth 1 ! -name jsconfig.json ! -name gpui-kit.d.ts -exec rm -rf {} +
      run cp -RL --no-preserve=mode ${juhas}/mods/juhas/. "$juhasDirectory/"
    '';

    home.activation.herdrAppJuhasTab = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      juhasTabDirectory=${config.xdg.configHome}/herdr-app/mods/juhas-tab
      run mkdir -p "$juhasTabDirectory"
      run find "$juhasTabDirectory" -mindepth 1 -maxdepth 1 ! -name jsconfig.json ! -name gpui-kit.d.ts -exec rm -rf {} +
      run cp -RL --no-preserve=mode ${herdr-app-juhas-tab}/. "$juhasTabDirectory/"
    '';
  };
}
