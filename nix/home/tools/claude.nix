# Claude Code: settings, hooks and the instructions only Claude Code needs; shared instructions and skills are in
# agents.nix. Settings that must not be published, such as those naming the employer's private repositories, live only
# in ~/.claude/settings.private.json on the machine and are laid over these.
{
  config,
  lib,
  pkgs,
  dotfiles,
  ...
}:
let
  # Linked to the working tree, not the Nix store, because Claude Code edits CLAUDE.md and skills in place.
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/claude/${path}";
  configDir = "${config.home.homeDirectory}/.claude";
  # settings.json as the last switch wrote it, to tell what changed since.
  applied = "${config.xdg.stateHome}/dotfiles/claude-settings.json";
in
{
  programs.claude-code = {
    enable = true;
    # Installed by Homebrew, so that it can update itself.
    package = null;
    inherit configDir;
    # settings.json stays a plain file that Claude Code can write to; these values are merged into it on switch.
    mutableSettings = true;
    settings = lib.importJSON ../../../claude/settings.json;
  };

  # entryBefore and entryAfter ignore a name that does not exist, so a rename upstream would silently run the steps
  # below in the wrong order and lose the changes they keep.
  assertions = [
    {
      assertion = config.home.activation ? claudeCodeSettings;
      message = "home-manager no longer has the claudeCodeSettings activation step that claude.nix orders its own around";
    }
  ];

  # Before home-manager's merge, which would overwrite what changed in settings.json since the last switch.
  home.activation.claudeCodeSettingsSync = lib.hm.dag.entryBefore [ "claudeCodeSettings" ] ''
    mkdir -p "$(dirname ${applied})"
    PATH="${pkgs.jq}/bin:$PATH" CLAUDE_SETTINGS_JQ=${../../../claude/jq} run ${../../../claude/hooks/sync-private-settings.sh} --switch
  '';

  # After home-manager's merge, which replaces arrays: the private hooks and autoMode rules sit in the same arrays as the
  # ones above, so they are joined in instead.
  home.activation.claudeCodePrivateSettings = lib.hm.dag.entryAfter [ "claudeCodeSettings" ] ''
    private="${configDir}/settings.private.json"
    settings="${configDir}/settings.json"
    if [[ -f "$private" && -f "$settings" ]]; then
      unpinned="$(${pkgs.jq}/bin/jq -r -f ${../../../claude/jq/unpinned-marketplaces.jq} "$private")"
      if [[ -n "$unpinned" ]]; then
        echo "$private: pin these marketplaces with a full commit SHA in source.ref:" >&2
        echo "$unpinned" | sed 's/^/  /' >&2
        exit 1
      fi
      merged="$(mktemp)"
      ${pkgs.jq}/bin/jq -L ${../../../claude/jq} --argjson overlay "$(<"$private")" -f ${../../../claude/jq/merge.jq} "$settings" > "$merged"
      run install -m 600 "$merged" "$settings"
      rm -f "$merged"
    fi
    [[ -f "$settings" ]] && run install -m 600 "$settings" ${applied}
    rm -f ${applied}.switching
  '';

  home.file = {
    ".claude/CLAUDE.md".source = link "CLAUDE.md";
    ".claude/hooks/dotfiles-drift.sh".source = link "hooks/dotfiles-drift.sh";
    ".claude/hooks/herdr-agent-state.sh".source = link "hooks/herdr-agent-state.sh";
    ".claude/hooks/install-guard.sh".source = link "hooks/install-guard.sh";
    ".claude/hooks/sync-private-settings.sh".source = link "hooks/sync-private-settings.sh";
    ".claude/hooks/japanese-reply-guard.sh".source = link "hooks/japanese-reply-guard.sh";
    ".claude/hooks/x-link-context.sh".source = link "hooks/x-link-context.sh";
  };

  xdg.configFile."ccstatusline/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/ccstatusline/settings.json";
}
