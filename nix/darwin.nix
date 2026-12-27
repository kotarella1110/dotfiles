# The Mac itself: Nix, Homebrew, and the user that home-manager sets up.
{
  config,
  lib,
  pkgs,
  username,
  # Where this repository is cloned, relative to the home directory (set per Mac in flake.nix).
  dotfiles,
  hostName,
  inputs,
  ...
}:
let
  home = "/Users/${username}";
  # Files that tools write to are linked here instead of into the Nix store.
  dotfilesDir = "${home}/${dotfiles}";
  commands =
    lib.mapAttrs
      (
        name: vars:
        pkgs.writeShellApplication {
          inherit name;
          runtimeInputs = [
            pkgs.coreutils
            pkgs.findutils
            pkgs.gawk
            pkgs.git
            pkgs.gnugrep
            pkgs.jq
          ];
          text = vars + builtins.readFile ../bin/${name};
        }
      )
      {
        dotfiles-doctor = ''
          BREWFILE=${pkgs.writeText "Brewfile" config.homebrew.brewfile}
          DOTFILES=${dotfilesDir}
        '';
        dotfiles-sync = ''
          DOTFILES=${dotfilesDir}
          HOST=${hostName}
        '';
        dotfiles-private = "";
        dotfiles-lock-age = ''
          DOTFILES=${dotfilesDir}
        '';
      };
in
{
  nixpkgs.hostPlatform = "aarch64-darwin";
  # Unfree packages are allowed one by one.
  nixpkgs.config.allowUnfreePredicate =
    pkg:
    builtins.elem (lib.getName pkg) [
      "vscode-extension-anthropic-claude-code"
      "vscode-extension-bmewburn-vscode-intelephense-client"
      "vscode-extension-mhutchie-git-graph"
      "vscode-extension-ms-vscode-remote-remote-containers"
    ];

  imports = [ ./macos.nix ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  # devbox pins each package to its own nixpkgs commit, so the store grows faster than with one nixpkgs alone.
  nix.gc = {
    automatic = true;
    options = "--delete-older-than 30d";
  };
  nix.optimise.automatic = true;

  security.pam.services.sudo_local.touchIdAuth = true;

  # home-manager runs compinit for the user; running it here too only slows every new shell.
  programs.zsh.enableGlobalCompInit = false;

  fonts.packages = with pkgs.nerd-fonts; [
    fira-code
    hack
    roboto-mono
  ];

  system.primaryUser = username;
  users.users.${username}.home = home;

  # GUI apps, and the commands nixpkgs does not have, stay in Homebrew. Anything installed but not listed here stops
  # the switch (cleanup = "check"), so a package that `brew install` added is noticed; "uninstall" would remove it
  # without asking.
  homebrew = {
    enable = true;
    onActivation.cleanup = "check";
    brews = [
      "crit"
      # The one in nixpkgs has to build zig from source, and that build fails.
      "herdr"
    ];
    casks = [
      "1password"
      # The app unlocks op with Touch ID; not proven to work with an op installed by Nix.
      "1password-cli"
      "claude"
      # Updates itself, which a package in the Nix store cannot do.
      "claude-code"
      "cyberduck"
      "discord"
      "docker-desktop"
      "ghostty"
      "google-chrome"
      # Cursor, renamed.
      "grok-build-app"
      "herdr-app"
      "karabiner-elements"
      "keycastr"
      "rex-app"
      "slack"
      "visual-studio-code"
      "zoom"
    ];
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    # A file that is already there is renamed, not overwritten.
    backupFileExtension = "before-nix";
    extraSpecialArgs = {
      dotfiles = dotfilesDir;
      inherit hostName inputs;
    };
    users.${username} = ./home;
  };

  # Lists what is installed but not declared here, against the Brewfile this configuration generates.
  # The commands in bin/, with what they need to know about this Mac set at the top.
  environment.systemPackages = lib.attrValues commands;

  # The lock the system was built from, so that the next switch can tell which flake inputs it changes.
  environment.etc."dotfiles/flake.lock".source = ../flake.lock;

  # Runs before the switch changes anything. Flake inputs carry no release dates for the update bot to wait on, so the
  # wait happens here, where they would start to run.
  system.activationScripts.preActivation.text = ''
    if [[ -f /run/current-system/etc/dotfiles/flake.lock ]]; then
      if ! young="$(/usr/bin/sudo -u ${username} -H ${commands.dotfiles-lock-age}/bin/dotfiles-lock-age flake \
          /run/current-system/etc/dotfiles/flake.lock "$systemConfig/etc/dotfiles/flake.lock")"; then
        printf >&2 '\e[1;31merror: このリポジトリに入ってから 7 日たっていない flake の入力がある\e[0m\n%s\n' "$young"
        printf >&2 '待ってから適用し直す。自分で上げたもので急ぐなら: dotfiles-lock-age allow "%s/flake.lock"\n' ${dotfilesDir}
        exit 2
      fi
    fi
  '';

  system.stateVersion = 7;
}
