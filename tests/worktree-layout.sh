#!/usr/bin/env bash
# Usage: worktree-layout.sh <repo root>
root="$1"
# shellcheck source=tests/lib.sh
source "$root/tests/lib.sh"

calls="$work/herdr.log"
export HERDR_BIN_PATH="$work/herdr"
cat > "$HERDR_BIN_PATH" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$FAKE_HERDR_LOG"
case "$1 $2" in
  "pane list") echo '{"result":{"panes":[{"pane_id":"w2:p1"}]}}' ;;
  *) echo '{"result":{}}' ;;
esac
SH
chmod +x "$HERDR_BIN_PATH"
export FAKE_HERDR_LOG="$calls"

worktree="$work/wt/api"
mkdir -p "$worktree"
event() {
  jq -nc --arg dir "$worktree" --argjson open "$1" \
    '{data: {already_open: $open, worktree: {path: $dir}, workspace: {workspace_id: "w2", pane_count: 1}}}'
}
layout() { : > "$calls"; HERDR_PLUGIN_EVENT_JSON="$(event "$1")" bash "$root/herdr/local-plugins/worktree-layout/layout.sh"; }

it "a new worktree gets a shell, reviewr and Claude Code in its first pane"
layout false || fail "exited non-zero"
assert_contains "$(cat "$calls")" "pane split w2:p1 --direction down"
assert_contains "$(cat "$calls")" "plugin pane open --plugin persiyanov.reviewr"
assert_contains "$(cat "$calls")" "agent start claude-w2 --kind claude --pane w2:p1"

it "a worktree reserved for a herdr-claude-code-agent-teams teammate gets the layout but no Claude Code"
reserved="$XDG_STATE_HOME/herdr-claude-code-agent-teams/reserved-worktrees/$(printf '%s' "$worktree" | tr '/' '%')"
mkdir -p "$(dirname "$reserved")"
: > "$reserved"
layout false || fail "exited non-zero"
assert_contains "$(cat "$calls")" "plugin pane open --plugin persiyanov.reviewr"
[[ $(cat "$calls") == *"agent start"* ]] && fail "started Claude Code next to the teammate"
rm -f "$reserved"

it "a marker left over from a teammate that never started does not stop Claude Code"
mkdir -p "$(dirname "$reserved")"
touch -t 202001010000 "$reserved"
layout false || fail "exited non-zero"
assert_contains "$(cat "$calls")" "agent start claude-w2 --kind claude --pane w2:p1"
rm -f "$reserved"

it "a workspace that was already open is left alone"
layout true || fail "exited non-zero"
assert_eq "$(cat "$calls")" ""

finish
