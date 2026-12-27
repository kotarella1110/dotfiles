#!/usr/bin/env bash
# このフォルダでの会話が残っていれば続きから、なければ新しく Claude Code を始める
project=$(printf '%s' "$PWD" | sed 's/[^a-zA-Z0-9]/-/g')
for f in "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects/$project"/*.jsonl; do
  [ -e "$f" ] && exec claude --continue
  break
done
exec claude
