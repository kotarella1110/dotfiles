# 実装役 ↔ レビュー役ループ

自分（実装役）が変更を終えたら、別のエージェントを起動して差分をレビューさせる。置き場所は `layout.md` に従う。

```bash
pane=$(herdr pane split --current --direction right --ratio 0.5 --cwd "$PWD" --no-focus | jq -r '.result.pane.pane_id')
herdr agent start reviewer --kind codex --pane "$pane"
herdr agent prompt reviewer "git diff main...HEAD と未コミットの変更をレビューし、修正が必要な指摘だけを『ファイル:行 - 問題 - 修正案』の箇条書きで返して。指摘が無ければ LGTM とだけ返して。コードは編集しないで。" --wait --timeout 600000
herdr agent read reviewer --source recent-unwrapped --lines 200
```

- `--kind` はユーザーの指定に従う。指定が無ければ自分と別系統のモデル（自分が Claude なら codex）を選ぶ。同じモデルだと同じ見落としをしやすいため。codex は teammate にできないので、リーダーでも `agent start` で起動する
- 指摘を取り込んだら同じ reviewer に再レビューを依頼し、LGTM か指摘が出尽くすまで最大 3 往復で止める
- reviewer が `blocked` になったら回答を自分で決めず `herdr agent read` で内容を確認し、ユーザーに判断を仰ぐ
- 終わったら reviewer の pane はユーザーが結果を見られるよう残し、閉じるかはユーザーに任せる
