# gh, and commands that wait for something to happen on GitHub. agents/AGENTS.md tells coding agents to use them.
{ pkgs, ... }:
let
  # Runs with its own bash, gh and jq, whatever is on PATH. Building it runs shellcheck.
  script =
    name:
    pkgs.writeShellApplication {
      inherit name;
      runtimeInputs = [
        pkgs.coreutils
        pkgs.gh
        pkgs.jq
      ];
      text = builtins.readFile (../../../bin + "/${name}");
    };
in
{
  # Also makes gh the git credential helper for github.com.
  programs.gh = {
    enable = true;
    settings = {
      git_protocol = "ssh";
      aliases.co = "pr checkout";
    };
    # Its skill is linked from the same package in agents.nix.
    extensions = [ pkgs.gh-stack ];
  };

  home.packages = [
    (script "gh-pr-listen")
    (script "gh-inbox-listen")
  ];
}
