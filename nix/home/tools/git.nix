# Git. Commits and tags are signed with an SSH key kept in 1Password, so the private key never has to be copied to
# a new Mac.
{
  config,
  lib,
  dotfiles,
  ...
}:
let
  email = "kotarella1110@gmail.com";
  signingKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAISqKLU8EJHWivX4Nk0jmBGEsUWoGzDJ+ddZNpBwibq";
in
{
  programs.git = {
    enable = true;

    signing = {
      format = "ssh";
      key = signingKey;
      signer = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign";
      signByDefault = true;
      allowedSigners = "${email} ${signingKey}";
    };

    ignores = [
      ".serena"
      "**/.claude/settings.local.json"
    ];

    settings = {
      user = {
        name = "kotarella1110";
        inherit email;
      };
      init.defaultBranch = "main";
      rebase.updateRefs = true;
    };
  };

  # This repository's pre-commit hook stops words listed in ~/.config/dotfiles/private-words. A repository's hooks path
  # lives in its own .git/config, which home-manager cannot declare, so it is set here on each switch.
  home.activation.dotfilesGitHooks = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ -d ${dotfiles}/.git ]]; then
      run ${config.programs.git.package}/bin/git -C ${dotfiles} config core.hooksPath .githooks
    fi
  '';
}
