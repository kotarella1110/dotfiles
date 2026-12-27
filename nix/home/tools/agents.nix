# Instructions and skills shared by every coding agent. AGENTS.md is the common format most agents read, and
# ~/.agents/skills is the common skills folder; agents that read neither get them in their own module (claude.nix).
# A skill added to agents/skills is linked without listing it here.
{
  config,
  lib,
  pkgs,
  dotfiles,
  inputs,
  ...
}:
let
  # Linked to the working tree, not the Nix store, because agents edit these in place.
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/agents/${path}";
  own = lib.mapAttrs (name: _: link "skills/${name}") (
    lib.filterAttrs (_: type: type == "directory") (builtins.readDir ../../../agents/skills)
  );
  # Skills from other repositories, pinned by flake.lock or by the nixpkgs package they ship with.
  external = {
    find-skills = "${inputs.vercel-labs-skills}/skills/find-skills";
    # The same source as the gh extension in github.nix, so the skill describes the installed version.
    gh-stack = "${pkgs.gh-stack.src}/skills/gh-stack";
  };
  skills = own // external;

  # herdr comes from Homebrew, so its skill can only be read from the installed herdr, on switch.
  herdrSkill = "${config.home.homeDirectory}/.agents/skills/herdr";

  linkSkills = dir: lib.mapAttrs' (name: source: lib.nameValuePair "${dir}/${name}" { inherit source; });
in
{
  home.file = {
    ".agents/AGENTS.md".source = link "AGENTS.md";
    # Codex reads its global instructions from ~/.codex/AGENTS.md and skills from ~/.agents/skills.
    ".codex/AGENTS.md".source = link "AGENTS.md";
  }
  // linkSkills ".agents/skills" skills
  # Claude Code reads only its own skills folder, and imports AGENTS.md from CLAUDE.md.
  // linkSkills ".claude/skills" (
    skills // { herdr = config.lib.file.mkOutOfStoreSymlink herdrSkill; }
  );

  home.activation.herdrSkill = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ -x /opt/homebrew/bin/herdr ]]; then
      skill="$(mktemp)"
      if /opt/homebrew/bin/herdr --skill > "$skill"; then
        run mkdir -p ${herdrSkill}
        run install -m 644 "$skill" ${herdrSkill}/SKILL.md
      fi
      rm -f "$skill"
    fi
  '';
}
