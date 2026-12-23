{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.herdr;

  herdr-app-keys = lib.recursiveUpdate (lib.importJSON "${pkgs.herdr-app.src}/defaults/keys.json") {
    global = (lib.importJSON "${pkgs.herdr-nvim.src}/herdr-app/keys.json").linux.global // {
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

  herdr-nvim-panels =
    node:
    (
      if node.id or null == "files" then
        node
        // {
          content = {
            mod = "herdr-nvim";
            props.replaces = node.content;
          };
        }
      else if node.id or null == "changes" then
        node
        // {
          content = node.content // {
            mod = "nvim-changes";
          };
        }
      else
        node
    )
    // lib.optionalAttrs (node ? children) { children = map herdr-nvim-panels node.children; };

  herdr-app-nvim-layout =
    herdr-nvim-panels (lib.importJSON "${pkgs.herdr-app.src}/defaults/layouts/main.json")
    // {
      cloned_from = {
        name = "main";
        inherit (pkgs.herdr-app) version;
      };
      floating = [
        {
          id = "herdr-nvim-sync";
          content = {
            mod = "herdr-nvim";
            props.role = "sync";
          };
          edge = "bottom";
          align = "end";
        }
      ];
      link_handlers = [ "nvim-links" ];
    };

  herdr-app-nvim-links-mod = pkgs.writeText "herdr-app-nvim-links-mod.json" (
    builtins.toJSON {
      place = "none";
      title = "Open file links in nvim";
      link_handlers = [
        {
          kind = "file";
          pattern = ".";
        }
      ];
    }
  );

  herdr-app-nvim-links-handler = pkgs.writeText "herdr-app-nvim-links-link.js" ''
    import { appHome, exec } from "herdr";

    export async function handleLink({ link, source }) {
      if (!link.path || !source.tab) return "pass";
      const target = [link.path, link.line, link.column].filter(Boolean).join(":");
      const result = await exec(`''${appHome()}/mods/herdr-nvim/bin/herdr-nvim`, ["open", "--tab", source.tab, target]);
      return result.code === 0 ? "handled" : "pass";
    }
  '';

  # Change the Herdr Changes panel so that a click on a file opens it in the tab's nvim, with a Review
  # button that opens Juhas.
  herdr-app-nvim-changes-mod = pkgs.runCommand "herdr-app-nvim-changes-mod" { } ''
    cp -R ${pkgs.herdr-app.src}/defaults/mods/changes $out
    chmod -R u+w $out
    patch -d $out -p1 < ${../../pkgs/herdr-app-nvim-changes.patch}
  '';

  herdr-nvim-pointer = pkgs.writeText "herdr-nvim-main.js" ''
    export * from "./gen/nix/main.js";
    export { default } from "./gen/nix/main.js";
  '';

  herdr-nvim-mark = pkgs.writeText "herdr-nvim-mark" ''
    # Written by herdr-nvim's herdr-app/install.sh
  '';

  herdr-nvim-install-record = pkgs.writeText "herdr-nvim-install.json" (
    builtins.toJSON {
      schema = 1;
      home = "${config.xdg.configHome}/herdr-app";
      app_bin = lib.getExe pkgs.herdr-app;
      runtime = pkgs.herdr-nvim;
      by = "herdr-nvim ${pkgs.herdr-nvim.version}";
    }
  );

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

    xdg.configFile."herdr-app/layouts/main-nvim.json".text = builtins.toJSON herdr-app-nvim-layout;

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

    home.activation.herdrNvim = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      mods=${config.xdg.configHome}/herdr-app/mods
      for name in herdr-nvim herdr-nvim-header; do
        run mkdir -p "$mods/$name"
        run find "$mods/$name" -mindepth 1 -maxdepth 1 ! -name jsconfig.json ! -name gpui-kit.d.ts ! -name .cache -exec rm -rf {} +
        run mkdir -p "$mods/$name/gen/nix"
        run cp -R --no-preserve=mode ${pkgs.herdr-nvim}/herdr-app/mods/$name/. "$mods/$name/gen/nix/"
        run cp "$mods/$name/gen/nix/mod.json" "$mods/$name/mod.json"
        run install -m644 ${herdr-nvim-pointer} "$mods/$name/main.js"
        run install -m644 ${herdr-nvim-mark} "$mods/$name/.herdr-nvim"
      done
      run install -m644 ${herdr-nvim-install-record} "$mods/herdr-nvim/gen/nix/install.json"
      run install -Dm755 ${pkgs.herdr-nvim}/bin/herdr-nvim-launch "$mods/herdr-nvim/bin/herdr-nvim"
      run install -Dm644 ${herdr-app-nvim-links-mod} "$mods/nvim-links/mod.json"
      run install -Dm644 ${herdr-app-nvim-links-handler} "$mods/nvim-links/link.js"
      run mkdir -p "$mods/nvim-changes"
      run cp -R --no-preserve=mode ${herdr-app-nvim-changes-mod}/. "$mods/nvim-changes/"
    '';
  };
}
