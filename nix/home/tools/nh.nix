# nh builds and applies the configuration, showing what changed: `nh darwin switch -H $DOTFILES_HOST`.
{ dotfiles, ... }:
{
  programs.nh = {
    enable = true;
    darwinFlake = dotfiles;
  };
}
