#!/usr/bin/env bash
# Usage: githooks.sh <repo root>
root="$1"
# shellcheck source=tests/lib.sh
source "$root/tests/lib.sh"

mkdir -p "$XDG_CONFIG_HOME/dotfiles"
printf '# comment\nacme\n' > "$XDG_CONFIG_HOME/dotfiles/private-words"
repo="$work/repo"
git init -q "$repo"
cp -R "$root/.githooks" "$repo/.githooks"
git -C "$repo" config core.hooksPath .githooks
commit() { git -C "$repo" commit -q -m "${1:-change}" >/dev/null 2>&1; }
stage() { mkdir -p "$(dirname "$repo/$1")"; printf '%s\n' "$2" > "$repo/$1"; git -C "$repo" add "$1"; }

it "a clean change is committed"
stage a.txt "hello"
commit || fail "refused"

it "a listed word in an added line stops the commit, whatever its case"
stage b.txt "works at ACME"
commit && fail "committed"
git -C "$repo" reset -q

it "an added line that starts with + is checked too"
stage c.txt "+acme"
commit && fail "committed"
git -C "$repo" reset -q

it "a listed word in a file name stops the commit"
stage acme-notes.txt ""
commit && fail "committed"
git -C "$repo" reset -q
rm -f "$repo"/*acme*

it "a removed line with a listed word does not stop the commit"
stage d.txt "acme"
git -C "$repo" commit -q --no-verify -m seed
stage d.txt "gone"
commit || fail "refused"

it "a listed word in the commit message stops the commit"
stage g.txt "fine"
commit "for Acme" && fail "committed"

it "a word that is not a valid pattern stops the commit instead of letting everything through"
printf 'acme\nfoo[bar\n' > "$XDG_CONFIG_HOME/dotfiles/private-words"
stage i.txt "plain"
commit "plain" && fail "committed"
printf 'acme\n' > "$XDG_CONFIG_HOME/dotfiles/private-words"

it "the commit is refused when the list is missing"
mv "$XDG_CONFIG_HOME/dotfiles/private-words" "$work/words"
commit "plain" && fail "committed"
mv "$work/words" "$XDG_CONFIG_HOME/dotfiles/private-words"

it "a push is stopped when a commit made without the hooks has a listed word"
repo="$work/repo2"
git init -q "$repo"
cp -R "$root/.githooks" "$repo/.githooks"
git -C "$repo" config core.hooksPath .githooks
git init -q --bare "$work/remote.git"
git -C "$repo" remote add origin "$work/remote.git"
stage a.txt "hello"
commit || fail "refused"
git -C "$repo" push -q origin HEAD:main >/dev/null 2>&1 || fail "clean push refused"
stage h.txt "acme"
git -C "$repo" commit -q --no-verify -m sneaky
git -C "$repo" push -q origin HEAD:main >/dev/null 2>&1 && fail "pushed"

finish
