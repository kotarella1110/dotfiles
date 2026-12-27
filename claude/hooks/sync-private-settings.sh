#!/usr/bin/env bash
# Writes what Claude Code, or anyone, changed in settings.json since the last switch into settings.private.json, so
# that the next switch keeps it. Run by the ConfigChange hook and at the start of a switch. Additions to keys that run
# commands or grant permissions are held in a pending file until the user accepts them.
#
#   sync-private-settings.sh            sync (ConfigChange hook)
#   sync-private-settings.sh --switch   sync at the start of a switch
#   sync-private-settings.sh --pending  print the held additions; exit 1 if there are any
#   sync-private-settings.sh --accept   write the held additions to settings.private.json
#   sync-private-settings.sh --reject   discard the held additions
set -euo pipefail

dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
live="$dir/settings.json"
private="$dir/settings.private.json"
state="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles"
applied="$state/claude-settings.json"
pending="$state/claude-settings.pending.json"
switching="$applied.switching"
# Activation runs a copy of this script from the Nix store, away from the jq files, so it passes their place.
lib="${CLAUDE_SETTINGS_JQ:-$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../jq}"

if [[ ${1:-} == --pending ]]; then
  [[ -s $pending ]] || exit 0
  jq . "$pending"
  exit 1
fi

# A private file that does not parse must not be read as empty: the result would be written over it.
if [[ -f $private ]] && ! jq -e 'type == "object"' "$private" >/dev/null 2>&1; then
  echo "${private/#$HOME/~} is not a JSON object; fix it before settings are synced" >&2
  exit 1
fi

write_private() {
  local tmp
  tmp="$(mktemp "$dir/.settings.private.XXXXXX")"
  cat > "$tmp"
  chmod 600 "$tmp"
  mv "$tmp" "$private"
}

case "${1:-}" in
  --accept)
    [[ -s $pending ]] || exit 0
    jq -L "$lib" --slurpfile held "$pending" 'include "settings"; merge(.; $held[0])' \
      <(if [[ -f $private ]]; then cat "$private"; else echo '{}'; fi) | write_private
    rm -f "$pending"
    echo "accepted; the next switch applies them" >&2
    exit 0
    ;;
  --reject)
    rm -f "$pending"
    exit 0
    ;;
esac

[[ -f $live && -f $applied ]] || exit 0

if [[ -e $switching ]]; then
  # A switch rewrites settings.json in steps, and one that failed leaves it half rewritten: neither is a change to keep.
  # The lock stays until a switch gets through, however old it is.
  if [[ ${1:-} == --switch ]]; then
    echo "the last switch did not finish; settings.json is not synced this time" >&2
  elif [[ -n "$(find "$switching" -mmin +10 2>/dev/null)" ]]; then
    echo "the last switch did not finish; settings.json is not synced until a switch gets through" >&2
  fi
  exit 0
fi
[[ ${1:-} == --switch ]] && touch "$switching"

# One sync at a time: two sessions changing settings at once would each write the private file from the same start.
mutex="$state/claude-settings.sync"
for _ in {1..50}; do
  if mkdir "$mutex" 2>/dev/null; then break; fi
  sleep 0.1
done
[[ -d $mutex ]] || { echo "another settings sync is running" >&2; exit 1; }
trap 'rmdir "$mutex"' EXIT

# Works from one copy of settings.json, so a change made while this runs is not taken into the snapshot unsynced.
snapshot="$(mktemp "$state/.claude-settings.XXXXXX")"
cp "$live" "$snapshot"

result="$(jq -L "$lib" --slurpfile applied "$applied" --slurpfile live "$snapshot" \
  'include "settings"; sync($applied[0]; $live[0])' \
  <(if [[ -f $private ]]; then cat "$private"; else echo '{}'; fi))"

if [[ "$(jq -c .private <<<"$result")" != "$(if [[ -f $private ]]; then jq -c . "$private"; else echo '{}'; fi)" ]]; then
  jq .private <<<"$result" | write_private
  echo "settings.private.json updated from the changes in settings.json" >&2
fi
if [[ "$(jq -c .held <<<"$result")" != null ]]; then
  jq -L "$lib" --argjson held "$(jq -c .held <<<"$result")" 'include "settings"; merge(.; $held)' \
    <(if [[ -s $pending ]]; then cat "$pending"; else echo '{}'; fi) > "$pending.new"
  mv "$pending.new" "$pending"
  echo "settings.json gained hooks, permissions or similar; held until accepted (dotfiles-sync status shows them)" >&2
fi
jq -r '.declared[] | "\(.): removed from settings.json, but declared in claude/settings.json; remove it there or the next switch restores it"' <<<"$result" >&2

if [[ ${1:-} == --switch ]]; then
  rm -f "$snapshot"
else
  chmod 600 "$snapshot"
  mv "$snapshot" "$applied"
fi
