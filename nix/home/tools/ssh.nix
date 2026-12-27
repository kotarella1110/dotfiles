# SSH client. Keys are not managed here; they are served by 1Password's SSH agent.
{ ... }:
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings = {
      "github.com" = {
        HostName = "github.com";
        IdentityAgent = "SSH_AUTH_SOCK";
        IdentityFile = "~/.ssh/github";
        User = "git";
        Port = 22;
      };
      "*" = {
        IdentityAgent = ''"~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"'';
        SendEnv = "-LC_* -LANG* -LC_CTYPE -LC_ALL";
        AddKeysToAgent = "yes";
        # Only Apple's ssh knows UseKeychain; an ssh from Nix would stop at it without this.
        IgnoreUnknown = "UseKeychain";
        UseKeychain = "yes";
        User = "kotarella1110";
      };
    };
  };
}
