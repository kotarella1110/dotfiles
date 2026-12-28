# SSH client. Keys are not managed here; they are served by 1Password's SSH agent.
{ ... }:
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings = {
      "github.com" = {
        HostName = "github.com";
        User = "git";
        Port = 22;
      };
      "*" = {
        IdentityAgent = ''"~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"'';
        SendEnv = "-LC_* -LANG* -LC_CTYPE -LC_ALL";
        User = "kotarella1110";
      };
    };
  };
}
