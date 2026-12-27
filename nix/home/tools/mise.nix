# Language runtimes and the development tools that projects pin (pnpm, apm, vite-plus), switched by each project's
# version file such as .node-version or the packageManager field of package.json.
# `mise use --global <tool>@<version>` changes the default and records it in mise/config.toml.
{ config, dotfiles, ... }:
{
  programs.mise.enable = true;

  # Linked to the working tree, not the Nix store, because mise use --global writes to it.
  xdg.configFile."mise/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/mise/config.toml";
}
