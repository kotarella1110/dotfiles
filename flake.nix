{
  description = "kotarella1110's dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Claude Code plugins, loaded by nix/home/tools/claude-plugins.nix.
    claude-plugins-official = {
      url = "github:anthropics/claude-plugins-official";
      flake = false;
    };
    # Pinned to the commits that claude-plugins-official lists for them, which Anthropic has looked at.
    claude-plugin-datadog = {
      url = "github:datadog-labs/claude-code-plugin/a1603119c813f528b2d925a0ccadd73bf930550b";
      flake = false;
    };
    claude-plugin-vercel = {
      url = "github:vercel/vercel-plugin/50af4780eed8b2f69bc2290d20c670744f1e739c";
      flake = false;
    };
    claude-plugin-figma = {
      url = "github:figma/mcp-server-guide/43a06ff1738935ad5c3d9b0437b5373aaf45cdc3";
      flake = false;
    };
    claude-plugin-cloudflare = {
      url = "github:cloudflare/skills/cbf893b954222276bf1af57e5f23379231e0efb9";
      flake = false;
    };
    claude-plugin-mattpocock = {
      url = "github:mattpocock/skills";
      flake = false;
    };
    claude-plugin-crit = {
      url = "github:tomasz-tomczyk/crit";
      flake = false;
    };
    claude-plugin-linkify = {
      url = "github:babarot/claude-linkify";
      flake = false;
    };
    claude-plugin-i-have-adhd = {
      url = "github:ayghri/i-have-adhd";
      flake = false;
    };

    # Agent skills from other repositories, linked by nix/home/tools/agents.nix.
    vercel-labs-skills = {
      url = "github:vercel-labs/skills";
      flake = false;
    };
  };

  outputs =
    inputs@{
      nixpkgs,
      nix-darwin,
      home-manager,
      nix-vscode-extensions,
      ...
    }:
    let
      # One entry per Mac, applied with `nh darwin switch -H <name>`: its account name (`id -un`), where this repository
      # is cloned on it relative to the home directory, and the module with what only that Mac has.
      hosts = {
        mac = {
          username = "kotarella1110";
          dotfiles = ".dotfiles";
          module = ./nix/hosts/mac.nix;
        };
      };
      pkgs = nixpkgs.legacyPackages.aarch64-darwin;
    in
    {
      darwinConfigurations = builtins.mapAttrs (
        name: host:
        nix-darwin.lib.darwinSystem {
          specialArgs = removeAttrs host [ "module" ] // {
            inherit inputs;
            hostName = name;
          };
          modules = [
            ./nix/darwin.nix
            host.module
            home-manager.darwinModules.home-manager
            { nixpkgs.overlays = [ nix-vscode-extensions.overlays.default ]; }
          ];
        }
      ) hosts;

      formatter.aarch64-darwin = pkgs.nixfmt;

      # The plugin inputs pinned to a commit are bumped by hand, never by the update bot: claude-plugins-official is the
      # source of truth for them, so this fails when it lists a different commit.
      checks.aarch64-darwin.claude-plugin-pins =
        let
          marketplace = builtins.fromJSON (
            builtins.readFile "${inputs.claude-plugins-official}/.claude-plugin/marketplace.json"
          );
          listedSha =
            name:
            let
              plugin = nixpkgs.lib.findFirst (p: p.name == name) null marketplace.plugins;
            in
            if plugin == null then "nothing (the plugin is no longer listed)" else plugin.source.sha;
          stale = builtins.filter (name: inputs."claude-plugin-${name}".rev != listedSha name) [
            "cloudflare"
            "datadog"
            "figma"
            "vercel"
          ];
          report = nixpkgs.lib.concatMapStringsSep "\n" (
            name: "claude-plugin-${name}: claude-plugins-official lists ${listedSha name}"
          ) stale;
        in
        pkgs.runCommand "claude-plugin-pins" { } (
          if stale == [ ] then
            "touch $out"
          else
            "printf '%s\\n' ${nixpkgs.lib.escapeShellArg report} >&2; exit 1"
        );

      checks.aarch64-darwin.claude-settings = pkgs.runCommand "claude-settings-test" { } ''
        failures="$(${pkgs.jq}/bin/jq -r -L ${./claude/jq} -f ${./claude/jq/test.jq} ${./claude/jq/tests.json})"
        if [ -n "$failures" ]; then echo "$failures" >&2; exit 1; fi
        touch $out
      '';

      checks.aarch64-darwin.scripts =
        pkgs.runCommand "dotfiles-script-tests"
          {
            nativeBuildInputs = with pkgs; [
              coreutils
              findutils
              gawk
              git
              gnugrep
              jq
            ];
          }
          ''
            failed=0
            for test in ${./tests}/*.sh; do
              [ "$(basename "$test")" = lib.sh ] && continue
              bash "$test" ${./.} || failed=1
            done
            [ "$failed" = 0 ] && touch $out
          '';

      # writeShellApplication checks the commands it packages; these are run as they are.
      checks.aarch64-darwin.shellcheck = pkgs.runCommand "dotfiles-shellcheck" { } ''
        cd ${./.}
        ${pkgs.shellcheck}/bin/shellcheck -x bin/dotfiles-bootstrap .github/scripts/*.sh claude/hooks/*.sh .githooks/{pre-commit,commit-msg,pre-push,private-words.sh} tests/*.sh
        touch $out
      '';
    };
}
