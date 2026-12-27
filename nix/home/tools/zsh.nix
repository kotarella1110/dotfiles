# zsh, with the prompt (starship), per-directory environments (direnv), and fuzzy search of files (fzf), directories
# (zoxide, as z) and history (atuin, on Ctrl-R) it starts.
#
# Coding agents run each command in a zsh that reads .zshenv and .zprofile, after loading .zshrc once. So .zshenv
# holds only what every command needs (PATH) and starts no process, and .zshrc changes no command's behaviour.
#
# The startup files stay in the home directory rather than under XDG_CONFIG_HOME: agents look for ~/.zshrc.
{ config, pkgs, ... }:
{
  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    # Written out instead of `eval "$(brew shellenv)"`, which starts a process in every `zsh -c`, including herdr's
    # popups and every command an agent runs. Homebrew comes last, so that a command from Nix wins over one left in
    # Homebrew.
    envExtra = ''
      export HOMEBREW_PREFIX=/opt/homebrew HOMEBREW_CELLAR=/opt/homebrew/Cellar HOMEBREW_REPOSITORY=/opt/homebrew
      export INFOPATH="/opt/homebrew/share/info:''${INFOPATH:-}"
      path=(''${path:#/opt/homebrew/*} /opt/homebrew/bin /opt/homebrew/sbin "$HOME/.docker/bin")
      fpath=(/opt/homebrew/share/zsh/site-functions $fpath)
    '';

    # The dump in the cache directory rather than the home directory.
    completionInit = ''
      autoload -U compinit
      mkdir -p "${config.xdg.cacheHome}/zsh"
      compinit -d "${config.xdg.cacheHome}/zsh/zcompdump-$ZSH_VERSION"
    '';

    history = {
      size = 100000;
      save = 100000;
      extended = true;
      share = true;
      ignoreSpace = true;
      ignoreAllDups = true;
      expireDuplicatesFirst = true;
    };

    # So that a command pasted with a trailing # comment runs as it would in a script.
    setOptions = [ "INTERACTIVE_COMMENTS" ];
  };

  home.packages = [ pkgs.zsh-completions ];
  home.sessionPath = [ "$HOME/.composer/vendor/bin" ];

  programs.starship.enable = true;
  programs.direnv.enable = true;

  # Keys and commands of their own only; nothing replaces cd, ls or grep, whose changed behaviour coding agents would
  # inherit from the shell they load.
  programs.fzf = {
    enable = true;
    # Ctrl-R is atuin's.
    historyWidget.command = "";
  };
  programs.zoxide.enable = true;
  programs.atuin = {
    enable = true;
    # The up arrow keeps walking this session's history; the whole history is on Ctrl-R.
    flags = [ "--disable-up-arrow" ];
    settings.update_check = false;
  };
}
