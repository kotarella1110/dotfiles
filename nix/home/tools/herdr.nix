# herdr's settings, the tab bar script and its plugins. Plugins from GitHub are installed on switch at the commit pinned
# here, and installed again when the pin moves; their checkouts and herdr's sessions are not kept here. A plugin taken
# off these lists stays installed until `herdr plugin uninstall <id>`: removing whatever is not listed would also remove
# plugins installed by hand.
{
  config,
  lib,
  dotfiles,
  ...
}:
let
  # Linked to the working tree, not the Nix store, so that herdr and editors can change them in place.
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/herdr/${path}";

  # Plugin ID, as `herdr plugin list` prints it, the GitHub repository it comes from and the commit of a release tag.
  # A commit rather than the tag, because `herdr plugin list` prints the commit, which is what says whether it moved.
  githubPlugins = {
    "kotarella1110.claude-code-agent-teams" = {
      source = "kotarella1110/herdr-claude-code-agent-teams";
      # renovate: datasource=github-tags depName=kotarella1110/herdr-claude-code-agent-teams version=v0.1.7
      rev = "5b791dec9a4e90c0c84886ed39085e2f63692ef9";
    };
    "persiyanov.reviewr" = {
      source = "persiyanov/herdr-reviewr";
      # renovate: datasource=github-tags depName=persiyanov/herdr-reviewr version=v0.52.2
      rev = "bb71050caa5d3a0b1a414527783eb7a772447f9f";
    };
  };
  localPlugins = {
    "local.worktree-layout" = "${config.xdg.configHome}/herdr/local-plugins/worktree-layout";
  };

  installPinned =
    id: plugin:
    assert lib.assertMsg (
      builtins.match "[0-9a-f]{40}" plugin.rev != null
    ) "herdr plugin ${id}: rev must be a commit";
    ''
      case "$installed" in
        *"[github:${plugin.source}@${plugin.rev}]"*) ;;
        *) run "$herdr" plugin install --ref ${lib.escapeShellArg plugin.rev} --yes ${lib.escapeShellArg plugin.source} </dev/null \
          || warnEcho "herdr: ${id} を ${plugin.rev} で入れられなかった" ;;
      esac
    '';

  linkLocal = id: source: ''
    case "$installed" in
      *"${id} "*) ;;
      *) run "$herdr" plugin link ${lib.escapeShellArg source} </dev/null || warnEcho "herdr: ${id} をリンクできなかった" ;;
    esac
  '';
in
{
  xdg.configFile = {
    "herdr/config.toml".source = link "config.toml";
    "herdr/bin/agent-status-counts".source = link "bin/agent-status-counts";
    "herdr/local-plugins/worktree-layout".source = link "local-plugins/worktree-layout";
  };

  # herdr comes from Homebrew, which nix-darwin runs before home-manager. A plugin that fails to install, offline for
  # example, only warns, so that the rest of the switch still happens.
  home.activation.herdrPlugins = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    herdr=/opt/homebrew/bin/herdr
    if [ -x "$herdr" ]; then
      installed="$("$herdr" plugin list 2>/dev/null || true)"
      ${lib.concatStrings (lib.mapAttrsToList installPinned githubPlugins)}
      ${lib.concatStrings (lib.mapAttrsToList linkLocal localPlugins)}
    fi
  '';
}
