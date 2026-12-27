#!/usr/bin/env bash
# Usage: sync-private-settings.sh <repo root>
root="$1"
source "$root/tests/lib.sh"
hook="$root/claude/hooks/sync-private-settings.sh"
export CLAUDE_SETTINGS_JQ="$root/claude/jq"
dir="$HOME/.claude"
state="$XDG_STATE_HOME/dotfiles"

reset() {
  rm -rf "$dir" "$state"
  mkdir -p "$dir" "$state"
  echo "$1" > "$state/claude-settings.json"
  echo "$2" > "$dir/settings.json"
  if [[ -n ${3:-} ]]; then echo "$3" > "$dir/settings.private.json"; fi
}

it "a changed setting is written to the private file and becomes the new snapshot"
reset '{"model":"opus"}' '{"model":"sonnet"}' '{"theme":"dark"}'
bash "$hook" 2>/dev/null
assert_json "$(cat "$dir/settings.private.json")" '{"theme":"dark","model":"sonnet"}'
assert_json "$(cat "$state/claude-settings.json")" '{"model":"sonnet"}'
[[ -n "$(find "$dir/settings.private.json" -perm 600)" ]] || fail "private file is not mode 600"

it "a private file is created when there is none"
reset '{}' '{"model":"sonnet"}'
bash "$hook" 2>/dev/null
assert_json "$(cat "$dir/settings.private.json")" '{"model":"sonnet"}'

it "a private file that does not parse is left as it is and the sync fails"
reset '{"model":"opus"}' '{"model":"sonnet"}' '{"env":{"K":"v"},}'
before="$(cat "$dir/settings.private.json")"
bash "$hook" 2>/dev/null && fail "exited 0"
assert_eq "$(cat "$dir/settings.private.json")" "$before"
assert_json "$(cat "$state/claude-settings.json")" '{"model":"opus"}'

it "added hooks and permissions are held, not written, until accepted"
reset '{}' '{"hooks":{"Stop":[{"c":"x"}]},"permissions":{"allow":["Bash(x)"],"deny":["Read(y)"]}}' '{}'
out="$(bash "$hook" 2>&1)"
assert_contains "$out" "held until accepted"
assert_json "$(cat "$dir/settings.private.json")" '{"permissions":{"deny":["Read(y)"]}}'
bash "$hook" --pending >/dev/null && fail "--pending exited 0 with held additions"
bash "$hook" --accept 2>/dev/null
assert_json "$(cat "$dir/settings.private.json")" '{"permissions":{"deny":["Read(y)"],"allow":["Bash(x)"]},"hooks":{"Stop":[{"c":"x"}]}}'
bash "$hook" --pending >/dev/null || fail "--pending exited 1 after accepting"

it "rejected additions are dropped"
reset '{}' '{"env":{"K":"v"}}' '{}'
bash "$hook" 2>/dev/null
bash "$hook" --reject
bash "$hook" --pending >/dev/null || fail "--pending exited 1 after rejecting"
assert_json "$(cat "$dir/settings.private.json")" '{}'

it "nothing is synced while a switch is under way"
reset '{"model":"opus"}' '{"model":"sonnet"}' '{}'
touch "$state/claude-settings.json.switching"
bash "$hook" 2>/dev/null
assert_json "$(cat "$dir/settings.private.json")" '{}'

it "a switch that failed earlier keeps stopping the sync, with a warning, however old the lock is"
reset '{"model":"opus","permissions":{"allow":["PUB","PRIV"]}}' '{"model":"sonnet","permissions":{"allow":["PUB"]}}' '{"permissions":{"allow":["PRIV"]}}'
touch -t 202001010000 "$state/claude-settings.json.switching"
out="$(bash "$hook" 2>&1)"
assert_contains "$out" "did not finish"
assert_json "$(cat "$dir/settings.private.json")" '{"permissions":{"allow":["PRIV"]}}'
out="$(bash "$hook" --switch 2>&1)"
assert_contains "$out" "did not finish"
assert_json "$(cat "$dir/settings.private.json")" '{"permissions":{"allow":["PRIV"]}}'

it "a switch syncs, takes the lock and leaves the snapshot to the end of the switch"
reset '{"model":"opus"}' '{"model":"sonnet"}' '{}'
bash "$hook" --switch 2>/dev/null
assert_json "$(cat "$dir/settings.private.json")" '{"model":"sonnet"}'
[[ -e "$state/claude-settings.json.switching" ]] || fail "no lock"
assert_json "$(cat "$state/claude-settings.json")" '{"model":"opus"}'

finish
