# worktree 並列ワーカー

独立したタスクを複数のエージェントに並列で任せる時だけ使う。書き込み権限を持つエージェントは 1 worktree に 1 体まで。

## リーダーのとき

SKILL.md の「teammate として起動する」の `route --worktree` で、teammate ごとに worktree を作る。herdr がリポジトリの workspace の下に worktree の workspace を開き、teammate はそこで動く。

```bash
teams=$(readlink -f "$HERDR_CLAUDE_CODE_AGENT_TEAMS_STATE/bin/tmux")
"$teams" route <topic> --worktree <リポジトリの絶対パス> --branch feat/<topic> --base origin/main
```

登録した `<topic>` の名前で Agent tool から teammate を起動し、メッセージで依頼する。teammate を止めると、失うものが無ければプラグインが worktree を消す。残したときは理由が通知に出る。

## リーダーでないとき

```bash
herdr worktree create --branch feat/<topic> --base main --label <topic>
```

返ってきた JSON から root pane の ID を読み、`herdr agent start <topic> --kind claude --pane <id> -- --model sonnet --advisor opus` で起動し（モデルは SKILL.md の「モデルの使い分け」に従う）、`herdr agent prompt <topic> "<タスクと完了条件>"` で依頼する（`--wait` を付けず次のワーカーへ進む）。全員に依頼したら `herdr agent wait <name>` で順に待ち、`herdr agent read` で結果を回収してユーザーに要約する。

## どちらでも

- ワーカーへの依頼文には完了条件（テストが通る、コミットまでする等）と、触ってよい範囲を必ず含める
- ブランチの push と worktree の削除（プラグインが残したものを含む）は、ユーザーの指示がある時だけ行う
