# Settings of apps installed by Homebrew, and of act.
{ config, dotfiles, ... }:
let
  # Linked to the working tree, not the Nix store, because Karabiner rewrites its file and the others are edited in
  # place.
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${path}";
in
{
  home.file = {
    "Library/Application Support/com.mitchellh.ghostty/config.ghostty".source = link "ghostty/config.ghostty";
    ".actrc".source = ../../../act/actrc;
  };

  xdg.configFile = {
    # The whole directory, because Karabiner replaces a linked karabiner.json with a plain file when it saves.
    "karabiner".source = link "karabiner";
    "rex/init.lua".source = link "rex/init.lua";
    "rex/claude-here.sh".source = link "rex/claude-here.sh";
  };
}
