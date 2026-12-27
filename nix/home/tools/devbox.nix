# Commands without configuration. `devbox global add <name>` installs one and records it in devbox/devbox.json, so it
# reaches another Mac with this repository. A command that gets configuration moves to its own file here.
{
  config,
  lib,
  pkgs,
  dotfiles,
  ...
}:
{
  home.packages = [ pkgs.devbox ];

  # Linked to the working tree, not the Nix store, because devbox writes to devbox.json and devbox.lock.
  xdg.dataFile."devbox/global/default".source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/devbox";

  # Only the directory, because `devbox global shellenv` starts devbox and would slow down every `zsh -c`. The rest of
  # the environment comes from .zshrc below.
  programs.zsh.envExtra = ''
    path=("${config.xdg.dataHome}/devbox/global/default/.devbox/nix/profile/default/bin" $path)
  '';

  # Before compinit, so that the completions of the commands devbox installs are found.
  programs.zsh.initContent = lib.mkOrder 550 ''
    eval "$(devbox global shellenv --init-hook)"
    fpath=("$DEVBOX_PACKAGES_DIR/share/zsh/site-functions" $fpath)
  '';
}
