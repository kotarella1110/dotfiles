#!/usr/bin/env bash
# worktree のワークスペースを次の配置にして Claude Code を起動する。
#
#   +-------------+---------+
#   | Claude Code | reviewr |
#   +-------------+---------+
#   | シェル                |
#   +-----------------------+
#
# 発想は babarot/dotfiles の herdr-worktree-layout から。
# macOS 標準の bash 3.2 で動くように書いている。必要なもの: jq
set -u
PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
herdr=${HERDR_BIN_PATH:-herdr}

log() { printf 'worktree-layout: %s\n' "$*" >&2; }

command -v jq >/dev/null 2>&1 || { log "jq が見つかりません (brew install jq)"; exit 1; }

event=${HERDR_PLUGIN_EVENT_JSON:-}
[ -n "$event" ] || { log "イベント情報がありません"; exit 1; }
field() { printf '%s' "$event" | jq -r "$1"; }

# すでに開いていた、または自分でペインを分けたワークスペースには触らない
[ "$(field '.data.already_open // false')" = false ] || exit 0
[ "$(field '.data.workspace.pane_count // 0')" = 1 ] || exit 0

dir=$(field '.data.worktree.path // empty')
workspace=$(field '.data.workspace.workspace_id // empty')
[ -d "$dir" ] && [ -n "$workspace" ] || { log "worktree の情報を読めません"; exit 1; }

# A teammate of herdr-claude-code-agent-teams moves into the first pane, so no Claude Code is started there.
# Checked before the layout: the plugin drops the marker once the teammate has moved in.
# A marker older than 10 minutes is left over from a teammate that never started.
state_home=${XDG_STATE_HOME:-}
case $state_home in /*) ;; *) state_home="$HOME/.local/state" ;; esac
reserved="$state_home/herdr-claude-code-agent-teams/reserved-worktrees/$(printf '%s' "$dir" | tr '/' '%')"
reserved_for_teammate=$(find "$reserved" -mmin -10 2>/dev/null)

# 最初からある 1 つのペインを Claude Code 用にする
main=$("$herdr" pane list --workspace "$workspace" | jq -r '.result.panes[0].pane_id // empty')
[ -n "$main" ] || { log "$workspace のペインが見つかりません"; exit 1; }

"$herdr" pane split "$main" --direction down --ratio 0.75 --cwd "$dir" --no-focus >/dev/null \
  || log "シェルのペインを作れませんでした"
"$herdr" plugin pane open --plugin persiyanov.reviewr --entrypoint pane --placement split \
  --target-pane "$main" --direction right --cwd "$dir" --no-focus >/dev/null \
  || log "reviewr を開けませんでした (未インストール?)"

if [ -n "$reserved_for_teammate" ]; then
  log "$dir は herdr-claude-code-agent-teams の teammate 用なので、Claude Code を起動しません"
  exit 0
fi

# この worktree での会話が残っていれば続きから始める
set --
project=$(printf '%s' "$dir" | sed 's/[^a-zA-Z0-9]/-/g')
for f in "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects/$project"/*.jsonl; do
  [ -e "$f" ] && set -- --continue
  break
done

# 新しいペインのシェルが起動し終わるまで、少し待ちながら試す
name="claude-$(printf '%s' "$workspace" | tr '[:upper:]' '[:lower:]')"
tries=0
while [ "$tries" -lt 40 ]; do
  out=$("$herdr" agent start "$name" --kind claude --pane "$main" --timeout 60000 -- "$@" 2>&1) && exit 0
  case $out in
    *agent_pane_busy* | *"shell prompt"* | *"available shell"*) sleep 0.5 ;;
    # 起動はしたが、フォルダの信頼確認などで人の入力を待っている
    *agent_not_ready*) exit 0 ;;
    *) break ;;
  esac
  tries=$((tries + 1))
done
log "Claude Code を起動できませんでした: $out"
exit 1
