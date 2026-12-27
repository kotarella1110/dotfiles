#!/usr/bin/env bash
# Writes, for every flake input a pull request moves, a link to the upstream changes and the diff of the files that run
# code on this Mac (hooks, MCP servers, scripts). A lock update shows only new hashes, and these are what to read before
# merging one.
#
# Usage: lock-changes.sh <flake.lock before> <flake.lock after>   (GH_TOKEN for the GitHub API)
set -euo pipefail

before=$1 after=$2
# What a Claude Code plugin runs (hooks, MCP and LSP servers, its commands) and what an agent follows as instructions.
runs_code='(^|/)(hooks/|bin/|scripts/|\.claude-plugin/|\.mcp\.json$|\.lsp\.json$)'
instructions='(^|/)(SKILL|AGENTS|CLAUDE)\.md$|(^|/)(agents|commands)/[^/]+\.md$'

jq -r --slurpfile old "$before" '
  .nodes | to_entries[]
  | select(.value.locked.type == "github")
  | select($old[0].nodes[.key].locked.rev != null and $old[0].nodes[.key].locked.rev != .value.locked.rev)
  | [.key, .value.locked.owner, .value.locked.repo, $old[0].nodes[.key].locked.rev, .value.locked.rev] | @tsv
' "$after" | while IFS=$'\t' read -r name owner repo from to; do
  echo "### ${name}"
  echo
  echo "https://github.com/${owner}/${repo}/compare/${from}...${to}"
  echo
  # Upstream text is untrusted: escaped into a <pre>, so it cannot add links, images or markup to the summary.
  gh api "repos/${owner}/${repo}/compare/${from}...${to}" |
    jq -r --arg runs_code "$runs_code" --arg instructions "$instructions" '
      def show: "<details><summary>\(.filename | @html)（\(.status)）</summary><pre>\(.patch // "（差分が大きすぎて表示されない）" | @html)</pre></details>";
      [.files[] | select(.filename | test($runs_code))] as $code
      | [.files[] | select(.filename | test($instructions))] as $prompts
      | "コードを動かすファイル: \($code | length) 件",
        ($code[] | show),
        "",
        "エージェントが従う指示（スキルなど）: \($prompts | length) 件",
        ($prompts[] | show),
        "",
        "ほかに変わったファイル: \(.files | length - ($code | length) - ($prompts | length)) 件",
        (if (.files | length) >= 300 then "（GitHub が返すのは 300 件まで。それより多いときはリンク先で読む）" else empty end)' ||
    echo "（差分を取れなかった。リンク先で読む）"
  echo
done
