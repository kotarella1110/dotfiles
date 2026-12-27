# Everything under the home directory. Each file in tools/ is imported, so adding a tool means adding a file, and
# removing one means deleting it.
{
  lib,
  dotfiles,
  hostName,
  ...
}:
let
  isModule = name: type: type == "regular" && lib.hasSuffix ".nix" name;
  modules = lib.filterAttrs isModule (builtins.readDir ./tools);
in
{
  imports = map (name: ./tools + "/${name}") (builtins.attrNames modules);

  # Where this repository is cloned on this Mac and the flake.nix host it is applied as, for the instructions and hooks
  # that point coding agents at it.
  home.sessionVariables = {
    DOTFILES = dotfiles;
    DOTFILES_HOST = hostName;
  };

  home.stateVersion = "27.05";
}
