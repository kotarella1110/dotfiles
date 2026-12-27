# herdr's settings, the tab bar script and its plugins. Plugins from GitHub are installed on switch; their checkouts and
# herdr's sessions are not kept here.
{
  config,
  lib,
  dotfiles,
  ...
}:
let
  # Linked to the working tree, not the Nix store, so that herdr and editors can change them in place.
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/herdr/${path}";

  # Plugin ID, as `herdr plugin list` prints it, and the GitHub repository it comes from.
  githubPlugins = {
    "kotarella1110.claude-code-agent-teams" = "kotarella1110/herdr-claude-code-agent-teams";
    "persiyanov.reviewr" = "persiyanov/herdr-reviewr";
  };
  localPlugins = {
    "local.worktree-layout" = "${config.xdg.configHome}/herdr/local-plugins/worktree-layout";
  };

  ensure =
    command: id: source:
    ''
      case "$installed" in
        *"${id} "*) ;;
        *) run "$herdr" plugin ${command} ${lib.escapeShellArg source} </dev/null || warnEcho "herdr: could not ${command} ${id}" ;;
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
      ${lib.concatStrings (lib.mapAttrsToList (ensure "install") githubPlugins)}
      ${lib.concatStrings (lib.mapAttrsToList (ensure "link") localPlugins)}
    fi
  '';
}
