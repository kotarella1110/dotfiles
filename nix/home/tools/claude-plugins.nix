# Claude Code plugins. Each comes from a flake input, so flake.lock pins its commit and Nix checks its contents; a plugin
# only changes when `nix flake update` moves it, and that diff is the time to read its hooks and .mcp.json, which run
# code on this machine. The employer's plugin is not here; it is in ~/.claude/settings.private.json.
{ inputs, ... }:
let
  official = name: "${inputs.claude-plugins-official}/plugins/${name}";
in
{
  programs.claude-code.plugins = {
    claude-code-setup = official "claude-code-setup";
    claude-md-management = official "claude-md-management";
    claude-security = official "claude-security";
    code-simplifier = official "code-simplifier";
    plugin-dev = official "plugin-dev";
    skill-creator = official "skill-creator";
    cloudflare = inputs.claude-plugin-cloudflare;
    datadog = inputs.claude-plugin-datadog;
    figma = inputs.claude-plugin-figma;
    vercel = inputs.claude-plugin-vercel;
    crit = "${inputs.claude-plugin-crit}/integrations/claude-code";
    i-have-adhd = inputs.claude-plugin-i-have-adhd;
    linkify = inputs.claude-plugin-linkify;
    mattpocock-skills = inputs.claude-plugin-mattpocock;
  };
}
