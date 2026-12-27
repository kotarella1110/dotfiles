# shellcheck shell=bash
# Sourced by the hooks. The list names what must not appear in this public repository, so it lives outside it.

hook=${hook:-private-words}
words="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/private-words"
# Stopping rather than skipping: on a new Mac the list is missing until it is restored, and a commit made then would go
# unchecked.
if [ ! -f "$words" ]; then
  echo "$hook: $words が無いので、公開してはいけない語を検査できない。dotfiles-private restore で取り出す" >&2
  exit 1
fi

patterns=$(mktemp)
trap 'rm -f "$patterns"' EXIT
grep -vE '^[[:space:]]*(#|$)' "$words" > "$patterns" || true

# Reads text on stdin and prints the lines with a listed word, case ignored. A word that is not a valid pattern stops
# the hook: grep would otherwise fail on every line and let everything through.
find_private_words() {
  [ -s "$patterns" ] || return 0
  local status=0
  grep -i -E -f "$patterns" || status=$?
  if [ "$status" -gt 1 ]; then
    echo "$hook: $words に正規表現として読めない語がある" >&2
    exit 1
  fi
}

report() {
  [ -z "$1" ] && return 0
  echo "$hook: 公開してはいけない語（$words）が入っている。リポジトリの外（~/.claude/settings.private.json など）に移すこと" >&2
  echo "$1" | cut -c1-200 >&2
  exit 1
}
