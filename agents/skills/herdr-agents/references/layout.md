# pane の配置

`herdr agent start` の相手を自分で置く時の規則。Agent teams の teammate は Claude Code が並べるので対象外。

左半分はユーザーと会話している pane の場所で、常に自分が使い、分割も譲渡もしない。相手は右半分に置き、この tab に入るのは 2 人まで。3 人目からは tab を足し、その tab は 2x2 で 4 人まで。herdr の split は pane 単位なので、右半分の全幅を使う 3 行目は後から作れない。

| 何人目 | 置き場所 | 作り方 |
|---|---|---|
| 1 | 自分の tab の右上 | 自分の pane を `right` で割る |
| 2 | 自分の tab の右下 | 1 人目の pane を `down` で割る |
| 3 | 新しい tab の全面 | `tab create` の root pane |
| 4 | その tab の右列 | 3 人目の pane を `right` で割る |
| 5 | その tab の左下 | 3 人目の pane を `down` で割る |
| 6 | その tab の右下 | 4 人目の pane を `down` で割る |
| 7 以降 | さらに新しい tab | 3〜6 を繰り返す |

```bash
# 1 人目は --current、2 人目以降は上の表の pane を割る
pane=$(herdr pane split --current --direction right --ratio 0.5 \
  --cwd <対象リポジトリの絶対パス> --no-focus | jq -r '.result.pane.pane_id')

# 3 人目以降は tab を足す
pane=$(herdr tab create --workspace "$HERDR_WORKSPACE_ID" \
  --cwd <対象リポジトリの絶対パス> --label <用途> --no-focus \
  | jq -r '.result.root_pane.pane_id')
```

`--ratio` は分割元が残す割合。
