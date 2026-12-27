#!/usr/bin/env bash
set -uo pipefail

command=$(jq -r '.tool_input.command // ""')

# A permission rule only matches the start of a command, so `npm install foo -g` or `cd x && brew install y` would get
# past it. Each command in a chain is checked here instead.
blocked=""
while IFS= read -r part; do
  part=$(sed -E 's/^[[:space:]]*(sudo[[:space:]]+)?//' <<<"$part")
  case "$part" in
    "brew install"* | "brew reinstall"* | "brew tap "*)
      blocked="$part" ;;
    "claude plugin install"* | "claude plugin marketplace add"* | "claude plugins install"*)
      blocked="$part" ;;
    "nix profile add"* | "nix profile install"* | "nix-env -i"* | "nix-env --install"*)
      blocked="$part" ;;
    "pipx install"* | "uv tool install"* | "cargo install"* | "go install"* | "gem install"* | "composer global require"* | "yarn global add"* | "mas install"*)
      blocked="$part" ;;
    "npm "* | "pnpm "* | "bun "*)
      if grep -qE '[[:space:]](i|install|add)([[:space:]]|$)' <<<"$part" && grep -qE '[[:space:]](-g|--global)([[:space:]]|$)' <<<"$part"; then
        blocked="$part"
      fi ;;
  esac
  [ -n "$blocked" ] && break
# Quoted strings and heredoc bodies are text, such as a commit message that mentions brew install, so they are dropped
# before the command is split into lines and chained commands.
done < <(perl -0777 -pe '
  s/<<-?\s*(["\x27]?)(\w+)\1.*?\n.*?\n\s*\2\s*(?:\n|\z)/\n/gs;
  s/"(?:\\.|[^"\\])*"//gs;
  s/\x27[^\x27]*\x27//gs;
  s/(&&|\|\||;|\|)/\n/g;
' <<<"$command")

[ -z "$blocked" ] && exit 0

jq -n --arg cmd "$blocked" --arg dir "${DOTFILES:-dotfiles のリポジトリ}" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: ("`" + $cmd + "` は止めた。この Mac のパッケージとプラグインは dotfiles（" + $dir + "）で宣言して入れる。直接入れると記録に残らず、別の Mac に入らない。dotfiles スキルを読み、そこに書かれた置き場所と手順で入れること。ユーザーが直接入れるよう明示したときだけ、その旨を伝えてユーザーに実行してもらう。")
  }
}'
