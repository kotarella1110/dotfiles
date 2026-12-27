#!/usr/bin/env bash
set -euo pipefail

if [ $# -eq 0 ]; then
  echo "usage: fetch-tweet.sh <x.com or twitter.com status URL>..." >&2
  exit 64
fi

status_path_of() {
  printf '%s\n' "$1" |
    sed -nE 's#^https?://([a-z]+\.)?(x|twitter|fxtwitter|fixupx|vxtwitter)\.com/([A-Za-z0-9_]+)/status(es)?/([0-9]+).*#\3/status/\5#p'
}

render_tweet='
  def media_lines: [(.media.all // [])[] | "- [\(.type)] \(.url)"] | join("\n");
  def article_body:
    if .article then
      "## \(.article.title // "")\n\n" + ([(.article.content.blocks // [])[] | .text] | join("\n\n"))
    else "" end;
  def render:
    "@\(.author.screen_name) (\(.author.name)) / \(.created_at)\n\(.url)\n\n\(.text)"
    + (if .replying_to then "\n\n(返信先: @\(.replying_to))" else "" end)
    + (media_lines | if . != "" then "\n\nメディア:\n" + . else "" end)
    + (article_body | if . != "" then "\n\n" + . else "" end);
  .tweet | render + (if .quote then "\n\n--- 引用元 ---\n" + (.quote | render) else "" end)
'

exit_code=0
for url in "$@"; do
  path=$(status_path_of "$url")
  if [ -z "$path" ]; then
    echo "対応していない URL: $url" >&2
    exit_code=1
    continue
  fi
  if ! response=$(curl -sS --fail --max-time 15 "https://api.fxtwitter.com/$path"); then
    echo "取得失敗: $url" >&2
    exit_code=1
    continue
  fi
  # 存在しないポストでも HTTP 200 で HTML が返ることがあるため、JSON の code で判定する
  if [ "$(jq -r '.code' <<<"$response" 2>/dev/null)" != "200" ]; then
    echo "取得失敗（非公開・削除済み・存在しないポストの可能性）: $url" >&2
    exit_code=1
    continue
  fi
  jq -r "$render_tweet" <<<"$response"
  echo
done
exit "$exit_code"
