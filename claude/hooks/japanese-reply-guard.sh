#!/usr/bin/env bash
set -uo pipefail

input=$(cat)

# 書き直し後の応答で再び止めると無限ループになり得るため、修正の指示は 1 回だけにする
[ "$(jq -r '.stop_hook_active // false' <<<"$input")" = true ] && exit 0

transcript=$(jq -r '.transcript_path' <<<"$input")
[ -f "$transcript" ] || exit 0

# 複数行の発言を 1 行に収めるため、JSON の文字列のまま最後の 1 件を取り出す
prompt=$(jq -c '
  select(.type == "user" and (.isMeta | not))
  | .message.content
  | if type == "string" then .
    elif any(.[]; .type == "tool_result") then empty
    else map(select(.type == "text") | .text) | join("\n")
    end
  # system-reminder やスラッシュコマンドの展開もタグ付きの user エントリとして記録されるため除外する
  | select(length > 0 and (sub("^\\s+"; "") | startswith("<") | not))
' "$transcript" | tail -n 1)
[ -n "$prompt" ] || exit 0

jq -n --argjson prompt "$prompt" --argjson input "$input" '
  def kana: "[぀-ヿｦ-ﾟ]";
  def letter: "[A-Za-zÀ-ɏͰ-ϿЀ-ӿ぀-ヿ㐀-鿿가-힯ｦ-ﾟ]";
  def prose: gsub("```[\\s\\S]*?```|`[^`\\n]*`|https?://\\S+|<[^>\\n]+>|(?:~|\\.{0,2})?/[\\w.\\-/@]+"; " ");
  def japanese: prose | test(kana);
  def clearly_not_japanese:
    [prose | scan(letter)] as $letters
    | ($letters | length) >= 30
      and (([$letters[] | select(test(kana))] | length) / ($letters | length)) < 0.1;
  ($input.last_assistant_message // "") as $reply
  | if ($prompt | japanese) and ($reply | clearly_not_japanese) then
      {
        decision: "block",
        reason: "ユーザーは日本語で話しかけているのに、直前の応答が日本語以外で書かれていた。同じ内容を日本語で書き直して、もう一度最終的な応答として出すこと。コード・コマンド・固有名詞は原文のままでよい。"
      }
    else empty
    end
'
