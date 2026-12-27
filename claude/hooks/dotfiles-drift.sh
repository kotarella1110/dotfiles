#!/usr/bin/env bash
# Tells Claude at session start when this Mac and the dotfiles remote have drifted apart, in either direction. Prints
# nothing otherwise, so that sessions with nothing to sync carry no extra context.
set -euo pipefail

command -v dotfiles-sync >/dev/null || exit 0
drift=$(dotfiles-sync status --fetch-later) && exit 0

jq -n --arg drift "$drift" '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: ("dotfiles（$DOTFILES）とリモートにずれがある:\n" + $drift + "\n作業が一区切りしたら、同期する（dotfiles-sync スキル）かをユーザーに聞く。")}}'
