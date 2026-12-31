# shellcheck shell=bash
# Sourced by the tests: a throwaway HOME, and assertions that report the case and carry on, so one run lists every
# failure.
set -uo pipefail
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export HOME="$work/home" XDG_STATE_HOME="$work/home/.local/state" XDG_CONFIG_HOME="$work/home/.config"
unset CLAUDE_CONFIG_DIR
export GIT_CONFIG_GLOBAL="$work/gitconfig" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME" "$XDG_STATE_HOME" "$XDG_CONFIG_HOME"
git config --global user.name test
git config --global user.email test@example.com
git config --global init.defaultBranch main
git config --global commit.gpgsign false

failures=0
case_name=""
it() { case_name="$1"; }
fail() { echo "FAIL: $case_name: $*" >&2; failures=$((failures + 1)); }
assert_eq() { [[ "$1" == "$2" ]] || fail "expected [$2], got [$1]"; }
assert_json() { [[ "$(jq -cS . <<<"$1")" == "$(jq -cS . <<<"$2")" ]] || fail "expected $2, got $1"; }
assert_contains() { [[ "$1" == *"$2"* ]] || fail "expected output to contain [$2], got [$1]"; }
finish() { ((failures == 0)) || exit 1; }
