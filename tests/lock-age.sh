#!/usr/bin/env bash
# Usage: lock-age.sh <repo root>
root="$1"
# shellcheck source=tests/lib.sh
source "$root/tests/lib.sh"
age() { DOTFILES="$repo" bash "$root/bin/dotfiles-lock-age" "$@"; }
day=86400
export DOTFILES_NOW=$((1800000000))

repo="$work/repo"
git init -q "$repo"
flake() { jq -n --arg a "$1" --arg b "$2" '{nodes: {root: {}, a: {locked: {narHash: $a}}, b: {locked: {narHash: $b}}}}'; }
commit_lock() {
  flake "$1" "$2" > "$repo/flake.lock"
  git -C "$repo" add flake.lock
  GIT_COMMITTER_DATE="@$3 +0000" GIT_AUTHOR_DATE="@$4 +0000" git -C "$repo" commit -q -m lock
}
commit_lock a1 b1 $((DOTFILES_NOW - 30 * day)) $((DOTFILES_NOW - 30 * day))
cp "$repo/flake.lock" "$work/old.lock"

it "an entry brought into the repository less than 7 days ago is listed, with the days left"
commit_lock a2 b1 $((DOTFILES_NOW - 2 * day)) $((DOTFILES_NOW - 2 * day))
out="$(age flake "$work/old.lock" "$repo/flake.lock")" && fail "exited 0"
assert_contains "$out" "flake の a"
assert_contains "$out" "あと 5 日"
[[ $out == *"flake の b"* ]] && fail "an unchanged entry was listed"

it "the upstream date written by the author does not count, only when the commit came into this repository"
commit_lock a3 b1 $((DOTFILES_NOW - 1 * day)) $((DOTFILES_NOW - 90 * day))
age flake "$work/old.lock" "$repo/flake.lock" >/dev/null && fail "an entry with a forged old date passed"

it "an entry brought in 7 days ago or more passes"
commit_lock a4 b1 $((DOTFILES_NOW - 8 * day)) $((DOTFILES_NOW - 8 * day))
age flake "$work/old.lock" "$repo/flake.lock" >/dev/null || fail "exited 1"

it "an entry no commit has brought in yet counts as brought in now"
flake a5 b1 > "$repo/flake.lock"
out="$(age flake "$work/old.lock" "$repo/flake.lock")" && fail "exited 0"
assert_contains "$out" "あと 7 日"

it "an allowed entry passes however new it is"
age allow "$repo/flake.lock"
age flake "$work/old.lock" "$repo/flake.lock" >/dev/null || fail "exited 1"

it "devbox packages are checked by their resolved reference"
mkdir -p "$repo/devbox"
jq -n '{packages: {"jq@latest": {resolved: "github:NixOS/nixpkgs/old#jq"}}}' > "$work/old-devbox.lock"
jq -n '{packages: {"jq@latest": {resolved: "github:NixOS/nixpkgs/new#jq"}}}' > "$repo/devbox/devbox.lock"
git -C "$repo" add devbox
GIT_COMMITTER_DATE="@$((DOTFILES_NOW - day)) +0000" git -C "$repo" commit -q -m devbox
out="$(age devbox "$work/old-devbox.lock" "$repo/devbox/devbox.lock")" && fail "exited 0"
assert_contains "$out" "devbox の jq@latest"

it "nothing is listed when there is no earlier lock to compare with"
age flake "$work/none.lock" "$repo/flake.lock" || fail "exited 1"

finish
