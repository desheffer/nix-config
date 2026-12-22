{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.modules.claude;

  claude-plugins-official = pkgs.fetchFromGitHub {
    owner = "anthropics";
    repo = "claude-plugins-official";
    rev = "b664e152af5742dd11b6a6e5d7a65848a8c5a261";
    hash = "sha256-Dd3AZzGvVsXACixRdmQcEHT7FwPxOyGnvI67ypj+i+Y=";
  };

  claude-temporal-plugin = pkgs.fetchFromGitHub {
    owner = "temporalio";
    repo = "claude-temporal-plugin";
    rev = "bb095dbd4483b8b29a6953667677dbca8a85a18e";
    hash = "sha256-SBXErWk9inC74bH0nzbBCrmjnWdZ4ug0ZqLfWaXEEpg=";
  };

  superpowers = pkgs.fetchFromGitHub {
    owner = "obra";
    repo = "superpowers";
    rev = "b55764852ac78870e65c6565fb585b6cd8b3c5c9";
    hash = "sha256-cobQloF7Y6K0IC0/6xSnA2Io+fKgk2SRmCwoZZtVCco=";
  };

  claude-code-wrapped = pkgs.symlinkJoin {
    pname = "claude-code";
    inherit (pkgs.claude-code) version;
    paths = [ pkgs.claude-code ];
    buildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/claude \
        --prefix PATH : ${pkgs.nodejs}/bin \
        --add-flags "--plugin-dir ${claude-plugins-official}/plugins/code-simplifier" \
        --add-flags "--plugin-dir ${claude-temporal-plugin}" \
        --add-flags "--plugin-dir ${superpowers}" \
        --add-flags "--plugin-dir ${config.home.homeDirectory}/Code/gudea/dev-desheffer/claude" \
        --add-flags "--plugin-dir ${config.home.homeDirectory}/Code/gudea/llm-plugins/plugins/gudea-eng"
    '';
  };

  # `difit-cli [options]` reviews the branch against `origin/main`.
  # `difit-cli <commit-ish> [compare-with] [options]` reviews the given revisions.
  # `difit-cli reply <file>` adds the comment JSON in the file.
  # `difit-cli wait` blocks until a thread's last message is from someone other than Claude.
  difit-cli = pkgs.writeShellApplication {
    name = "difit-cli";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      case "''${1:-}" in
        comment)
          exec ${pkgs.difit}/bin/difit "$@"
          ;;
        reply)
          file="$2"
          shift 2
          exec ${pkgs.difit}/bin/difit comment add "$@" < "$file"
          ;;
        wait)
          shift
          while true; do
            feedback=$(${pkgs.difit}/bin/difit comment get "$@" --format json \
              | jq -c '[.threads[] | select(.messages[-1].author != "Claude")]')
            if [ "$feedback" != "[]" ]; then
              echo "$feedback"
              exit 0
            fi
            sleep 1
          done
          ;;
        -* | "")
          exec ${pkgs.difit}/bin/difit . origin/main --merge-base "$@"
          ;;
        *)
          exec ${pkgs.difit}/bin/difit "$@"
          ;;
      esac
    '';
  };

in
{
  options.modules.claude = {
    enable = lib.mkOption {
      type = lib.types.bool;
      description = "Whether to enable Claude Code.";
      default = false;
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      pkgs.difit
      difit-cli
    ];

    home.shellAliases = {
      cc = "claude --setting-sources user";
      CC = "claude --setting-sources user --settings '{\"sandbox\":{\"enabled\":false}}'";
    };

    programs.claude-code = {
      enable = true;
      package = claude-code-wrapped;

      mcpServers = {
        atlassian-rovo-mcp = {
          type = "http";
          url = "https://mcp.atlassian.com/v2/mcp";
        };
        sentry = {
          type = "http";
          url = "https://mcp.sentry.dev/mcp";
        };
      };

      settings = {
        permissions = {
          defaultMode = "auto";
          additionalDirectories = [
            "/nix/store"
          ];
          allow = [
            "Read(~/Code/**)"
            "Skill"
            "WebSearch"

            "Bash(cat *)"
            "Bash(cut *)"
            "Bash(diff *)"
            "Bash(file *)"
            "Bash(gh api search/*)"
            "Bash(gh issue list *)"
            "Bash(gh issue status *)"
            "Bash(gh issue view *)"
            "Bash(gh pr checks *)"
            "Bash(gh pr diff *)"
            "Bash(gh pr list *)"
            "Bash(gh pr status *)"
            "Bash(gh pr view *)"
            "Bash(gh release list *)"
            "Bash(gh release view *)"
            "Bash(gh repo list *)"
            "Bash(gh repo view *)"
            "Bash(gh run list *)"
            "Bash(gh run view *)"
            "Bash(gh run watch *)"
            "Bash(gh search *)"
            "Bash(gh status *)"
            "Bash(gh workflow list *)"
            "Bash(gh workflow view *)"
            "Bash(git blame *)"
            "Bash(git describe *)"
            "Bash(git diff *)"
            "Bash(git log *)"
            "Bash(git ls-files *)"
            "Bash(git ls-remote *)"
            "Bash(git ls-tree *)"
            "Bash(git remote -v)"
            "Bash(git rev-parse *)"
            "Bash(git show *)"
            "Bash(git status *)"
            "Bash(git worktree list *)"
            "Bash(grep *)"
            "Bash(head *)"
            "Bash(jq *)"
            "Bash(ls *)"
            "Bash(nix flake metadata *)"
            "Bash(nix flake show *)"
            "Bash(pwd *)"
            "Bash(sort *)"
            "Bash(stat *)"
            "Bash(tail *)"
            "Bash(tree *)"
            "Bash(uniq *)"
            "Bash(wc *)"
            "Bash(which *)"
          ];
          deny = [
            "Edit(~/Code/secrets/**)"
            "Read(~/.aws/**)"
            "Read(~/.kube/**)"
            "Read(~/.ssh/**)"
            "Read(~/Code/secrets/**)"
          ];
        };
        attribution = false;
        awaySummaryEnabled = false;
        feedbackDrafts = "off";
        feedbackSurveyRate = 0.0;
        outputStyle = "dev-desheffer:Clear";
        promptSuggestionEnabled = false;
        sandbox = {
          enabled = true;
          allowUnsandboxedCommands = false;
          excludedCommands = [
            "difit"
            "difit *"
            "difit-cli"
            "difit-cli *"
            "docker compose exec * ./gradlew *"
            "gh api repos/*/pulls/*/comments *"
            "gh pr view *"
            "make down"
            "make restart"
            "make start"
            "make stop"
            "make up"
            "nix build *"
            "nix eval *"
          ];
          failIfUnavailable = true;
          filesystem.allowWrite = [
            "~/Code"
          ];
          filesystem.denyRead = [
            "~/.aws"
            "~/.kube"
            "~/.ssh"
            "~/Code/secrets"
          ];
          filesystem.denyWrite = [
            "~/Code/secrets"
          ];
          network.allowedDomains = [
            "api.github.com"
            "github.com"
          ];
        };
        showTurnDuration = false;
        skillOverrides = {
          code-review = "off";
        };
        spinnerTipsEnabled = false;
        spinnerVerbs = {
          mode = "replace";
          verbs = [ "Processing" ];
        };
        theme = "dark";
        tui = "fullscreen";
      };
    };

    home.file."${config.home.homeDirectory}/.claude/settings.json".enable = false;

    home.activation.claudeSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      run install -Dm444 \
        ${config.home.file."${config.home.homeDirectory}/.claude/settings.json".source} \
        ${config.home.homeDirectory}/.claude/settings.json
    '';

    home.activation.claudeDiffSidebar = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      claudeJson=${config.home.homeDirectory}/.claude.json
      if [ -f "$claudeJson" ]; then
        tmp=$(mktemp)
        ${pkgs.jq}/bin/jq '.diffSidebarOpen = false' "$claudeJson" > "$tmp"
        run mv "$tmp" "$claudeJson"
      fi
    '';

    home.file.".claude/CLAUDE.md".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Code/gudea/dev-desheffer/claude/CLAUDE.md";
  };
}
