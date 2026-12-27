#!/bin/bash
set -euo pipefail

herdr_bin=$(command -v herdr || echo "$HOME/.local/bin/herdr")
[ -x "$herdr_bin" ] || { echo "herdr not found" >&2; exit 1; }
command -v jq > /dev/null || { echo "jq not found" >&2; exit 1; }
[ "${HERDR_ENV:-}" = 1 ] || { echo "not running inside herdr (HERDR_ENV != 1)" >&2; exit 1; }

here=${HERDR_WORKSPACE_ID:-}
[ -n "$here" ] || { echo "HERDR_WORKSPACE_ID is not set" >&2; exit 1; }
self_pane=${HERDR_PANE_ID:-}

[ $# -eq 0 ] || { echo "usage: ${0##*/}" >&2; exit 2; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

"$herdr_bin" workspace list \
  | jq -r '.result.workspaces[] | [.workspace_id, "\(.number) \(.label // "-")"] | @tsv' > "$tmp/labels"

"$herdr_bin" agent list \
  | jq -r --arg here "$here" --arg self "$self_pane" '
      .result.agents[]
      | [ .pane_id,
          (if .pane_id == $self then "self"
           elif .workspace_id == $here then "same"
           else "other" end),
          .workspace_id,
          "\(.agent // "?") \(.agent_status // "?")",
          (.cwd // "-"),
          (.name // ""),
          (.terminal_title_stripped // "") ]
      | @tsv' > "$tmp/agents"

lookup() { awk -F'\t' -v k="$1" -v n="$3" '$1==k {print $n; exit}' "$2"; }

printf 'pane\tscope\tworkspace\tagent\tcwd\tname\ttitle\n'
while IFS=$'\t' read -r pane scope ws state cwd name title; do
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$pane" "$scope" "$(lookup "$ws" "$tmp/labels" 2)" "$state" "$cwd" "$name" "$title"
done < "$tmp/agents"
