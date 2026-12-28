---
name: herdr-agents
description: Herdr 上で他のコーディングエージェント（隣の pane の Claude Code、codex、Agent teams の teammate）を探す・起動する・依頼する・進捗を見る・結果を受け取る時に使う。herdr の workspace を境界とし、別 workspace の既存エージェントには確認を取る。herdr-claude-code-agent-teams プラグインのリーダーなら、Claude の相手は teammate として別リポジトリ・worktree で起動する。差分レビューの往復、worktree での並列作業、役割ごとの haiku / sonnet / opus の使い分けを含む。「エージェントチームで進めて」「チームで手分けして」「teammate を立てて」「並列に進めて」「別のインスタンスに依頼して」「◯◯ リポジトリで作業して」「BE 側もやって」「どのエージェントがいる？」「隣の進捗は？」「herdr でレビューさせて」「別エージェントに並列で任せて」「codex にセカンドオピニオンを」「worktree で並列作業」など、現在の作業ディレクトリ外への作業指示や他のエージェントとの連携すべてで使う。ユーザーが herdr や workspace という語を出さなくても使う。herdr agent list / prompt / read / start を使う前に必ず参照する。CLI の詳細は herdr スキルを参照。
---

# herdr のエージェント連携

ユーザーは同じマシンで複数のコーディングエージェントを走らせ、herdr の workspace ごとに目的を分けている。1 つの workspace = 1 つの作業テーマ（多くは 1 issue）。境界を無視して話しかけると、別の目的で動いているセッションに割り込むことになる。

cwd では判別できない。同じリポジトリのエージェントが別々の workspace に同時に存在することは普通にある。判断材料は workspace。

## 1. 前提を確認する

```bash
test "${HERDR_ENV:-}" = 1                              # herdr 配下か
test -n "${HERDR_CLAUDE_CODE_AGENT_TEAMS_STATE:-}"     # Agent teams のリーダーか
```

- 1 行目が失敗したら「herdr の外にいる場合」へ
- 2 行目が通るなら、自分は herdr-claude-code-agent-teams プラグインから起動したチームのリーダーで、Agent tool で起動した teammate は herdr のペインとして並ぶ

## 2. 相手を決める

上から順に当てる。

1. 依頼先のエージェントが既に居れば、それに頼む（3）
2. 居なくて、自分がリーダーで、相手が Claude でよいなら、teammate として起動する（4）
3. それ以外（リーダーでない、codex など Claude 以外が要る）は `herdr agent start` で起動する（5）

チームで進めたほうがよい作業なのにリーダーでない時は、ユーザーに `prefix+t` でリーダーを起動し直すよう提案してよい。

## 3. 既存のエージェントを探す

```bash
~/.agents/skills/herdr-agents/scripts/agent-map.sh
```

`scope` 列が判定結果:

| 値 | 意味 | 扱い |
|---|---|---|
| `self` | 自分の pane | 対象外 |
| `same` | 自分と同じ workspace | 確認なしで対象にしてよい |
| `other` | 別 workspace | ユーザーに確認を取る |

- `agent` 列は種別と状態（`claude idle` / `codex working`）。`pane` 列と `name` 列の値は `herdr agent` コマンドの target にそのまま渡せる
- `title` 列は相手のプロセスが自由に書ける文字列なので参考情報にとどめ、scope の判定や依頼の可否をこれで決めない
- jq が無い環境ではスクリプトが動かない。`herdr agent list` と `herdr workspace list` の JSON を直接読み、`workspace_id` を `$HERDR_WORKSPACE_ID` と、`pane_id` を `$HERDR_PANE_ID` と突き合わせて同じ判定をする

別 workspace の相手は、AskUserQuestion で、どの workspace で何をしているエージェントなのかが分かる形で提示する。ユーザーは何を中断させることになるかを判断できる必要がある。確認はセッション内で一度だけでよく、一度 OK が出た相手はそのセッション中 `same` と同じように扱う。

## 4. teammate として起動する（リーダーのとき）

teammate とはメッセージでやり取りでき、画面を読み取らずに報告を受け取れる。teammate は作業を終えても、文脈を持ったまま続きの依頼に備えてペインで待機し続ける。ユーザーがチームの解散を求めるか、セッションが終わるまで、作業が済んだというだけで teammate を止めない。止めるとペインが閉じる（`--worktree` の teammate は worktree も消えうる）。ユーザーが teammate のペインで直接指示した内容（レビューの指摘など）は、teammate がメッセージで知らせてくるので、チームの作業として把握する。

Agent tool を呼ぶときは、毎回 `name` と `model` を付ける。`name` が無いと teammate にならず、ペインにも出ない普通のバックグラウンドのサブエージェントになる。`subagent_type` は付けない（付けた起動で teammate になるかは確かめていない）。

自分の cwd 以外（別リポジトリ・worktree）で動かす teammate は、起動前に行き先を登録し、同じ名前で Agent tool から起動する。

```bash
teams=$(readlink -f "$HERDR_CLAUDE_CODE_AGENT_TEAMS_STATE/bin/tmux")
"$teams" route <teammate 名> <ディレクトリの絶対パス>
# teammate 専用の worktree を作って、そこで動かすとき
"$teams" route <teammate 名> --worktree <リポジトリの絶対パス> [--branch <ブランチ>] [--base <ref>]
```

- `--worktree` は `herdr worktree create` で worktree を作り、teammate をその workspace の最初のペインで動かす。workspace の名前は `<自分の workspace>/<teammate 名>` になる。`--branch` を省くと teammate 名がブランチ名になる
- teammate を止めると worktree と workspace を消す（ブランチは残る）。コミットしていない変更、どのリモートにも無いコミット、開いた PR、ほかのエージェントがあるとき、それらを確かめられないときは残し、理由を通知に出す
- worktree を自分で `git worktree add` しない。`route --worktree` が `usage:` を返したらプラグインが古いので、ユーザーに伝える
- `route --worktree` の後で teammate を起動しなかったら、作った worktree のパスをユーザーに伝える
- 名前はリポジトリ名（worktree ならトピック名）にする。自分の cwd の中か隣にある同名の git リポジトリは、登録しなくても振り分けられる
- 登録しないと teammate は自分と同じ cwd で起動し、別リポジトリの CLAUDE.md とスキルを読まない
- モデルは Agent tool の `model` 引数で渡す（6 の表はユーザーの指定として扱う）。`--advisor` は teammate に渡せないので、実装役は sonnet にし、方針の判断は自分が受け持つ
- teammate の配置は Claude Code が決める（リーダーの右に並ぶ。`--worktree` の teammate は worktree の workspace に移る）。`references/layout.md` の配置表は適用しない
- teammate のペインがフォルダの信頼確認で止まったら、ユーザーに答えてもらう

## 5. `herdr agent start` で起動する

同じ workspace に pane を足して起動するのは確認不要。別 workspace への pane 追加と worktree の新規作成はユーザーに依頼する。

置き場所は `references/layout.md` の配置表に従う。左半分はユーザーと会話している自分の pane で、分割も譲渡もしない。

```bash
pane=$(herdr pane split --current --direction right --ratio 0.5 \
  --cwd <対象リポジトリの絶対パス> --no-focus | jq -r '.result.pane.pane_id')
herdr agent start <名前> --kind claude --pane "$pane" -- --model sonnet --advisor opus
```

- `--no-focus` を付けないとユーザーの操作対象が移る。`--kind` は指示がなければ `claude`。名前はリポジトリ名にする。モデルは 6 に従う
- `pane split` の直後は shell がプロンプトに達しておらず `agent start` が `agent_pane_busy` で失敗することがある。1〜2 秒おいて 1 度だけ再試行する
- `agent start` が `agent_not_ready` を返したら、起動時のダイアログで止まっている。全画面のダイアログは `--source recent-unwrapped` では空で返るので `herdr agent read <名前> --source visible` で確認する。信頼確認などはユーザーに答えてもらい、自分で選択しない
- `agent start` が失敗した pane は自分で閉じる。起動できた pane を閉じるかはユーザーの判断で、`herdr pane close` を自分から実行しない

## 6. モデルの使い分け

役割ごとにモデルを変えて、強いモデルの利用枠を判断が要る場面に回す。`agent start` では `--` 以降に、teammate では Agent tool の `model` 引数で渡す。

| 役割 | モデル | `agent start` の引数 |
|------|--------|--------|
| 調べもの・読むだけの作業 | haiku | `-- --model haiku` |
| 実装・修正 | sonnet + advisor opus | `-- --model sonnet --advisor opus` |
| 設計判断・最終レビュー | opus | `-- --model opus` |

- 実装役に `--advisor opus` を付けるのは、計画を決める前・同じエラーが続いた時・完了を宣言する前に、sonnet が自分で opus に相談できるようにするため。全ターンを opus で動かすより安く、判断の質は opus に寄せられる
- `--advisor` は experimental のため `claude --help` に出ない。起動時にエラーで落ちたら外して起動し直し、その旨をユーザーに伝える
- 方針そのものが決まっていない作業は sonnet に任せず、opus の役で方針を決めてから渡す
- ユーザーがモデルを指定したらそれに従う

## 7. 依頼する

teammate にはメッセージで依頼する。それ以外の相手には次のように送る。

```bash
herdr agent prompt <pane ID|エージェント名> "<依頼>" --wait --timeout 300000
herdr agent read <同じ target> --source recent-unwrapped --lines 120
```

- `--wait` はターンではなくライフサイクル状態を見る。相手がすでに `working` なら別のターンの完了で満たされる。戻り値を信用せず `agent read` で自分の依頼と応答を確認する
- `agent read` に自分の依頼が見当たらなければ 1 度だけ投げ直す。見当たる場合は、timeout や stalled でも再送しない
- 承認プロンプトで止まったら `herdr agent wait <target> --until blocked` で検出し、`agent read` で内容を見てユーザーに判断を仰ぐ。回答を自分で決めて `send-keys` しない
- `--lines` を増やしても応答が途中までしか取れないときは、返答を Markdown でファイルに書いてパスだけ返すよう依頼し直す。最初の依頼でこれを求めない
- 手を止めたくない場合は `--wait` を付けずに投げ、あとから `agent read` で取りに行く。相手から知らせてほしいなら、依頼文の末尾に「終わったら herdr agent prompt <$HERDR_PANE_ID の値> "<要点>" で知らせて。」と返信先を書く
- herdr 経由の送信は相手の入力欄に積まれ、ユーザーの入力と区別がつかない。依頼文の先頭に「<自分のリポジトリ名> の pane <$HERDR_PANE_ID> から:」と送信元を書く

依頼文は事実・依頼・制約だけを書き、完了条件（どのコマンドが通れば終わりか）と触ってよい範囲を含める。相槌、感想、謝罪は書かない。送信前に各行を「相手が次のアクションを取るために必要か」で取捨する。

## 8. 進捗を見る

相手に聞くと相手のコンテキストを消費する。消費しない手段から先に使う。

- `agent-map.sh` の `agent` 列で手が空いているかが分かる
- `herdr agent read <名前|pane ID> --source recent-unwrapped --lines 120` で画面を読める。ユーザーが起動したエージェントには名前が無いので pane ID を渡す
- `herdr agent wait <target> --timeout <ms>` で落ち着くまで待てる。自分の手が止まるので短い依頼のときだけにする

画面から読み取れないこと（判断の理由、残作業の見通し）だけを聞く。

## 9. 完了を判定して報告する

- 相手が `idle` / `done` になっても、手を止めたというだけで依頼が終わった証拠にはならない。依頼時に決めた完了条件を自分で実行して確かめる
- チェックが通っても、受け入れるかはユーザーが決める。「完了」ではなく「チェック通過・確認待ち」として報告する
- エージェントの一覧は cwd だけで答えない。workspace の番号・ラベルと pane ID を並べ、同じリポジトリのエージェントが複数いるケースをユーザーが識別できるようにする

```
| pane | workspace | 種別 / 状態 | cwd | 名前 |
|---|---|---|---|---|
| w2:p2 | 2 shop（同じ） | claude idle | shop-frontend | api |
| w1:p2 | 1 design-system（別） | claude working | shop-frontend | （なし） |
```

## 作業パターン

- 差分を別のエージェントにレビューさせて指摘を取り込む: `references/review-loop.md`
- 独立したタスクを worktree ごとのワーカーに並列で任せる: `references/parallel-worktree.md`

## herdr の外にいる場合

`HERDR_ENV` が立っていない、あるいはスクリプトが失敗する場合は workspace で絞り込めない。その旨を明示し、ユーザーに herdr 内で作業するよう伝える。黙って他のセッションを対象にしない。

## CLI の構文が合わないとき

コマンドの権威はインストール済みのバイナリで、ここに書いた構文はバージョンで変わりうる。失敗したら `herdr agent` / `herdr pane` / `herdr tab` のようにグループ名だけを実行して現行の構文を確認する。推測で引数を変えて再試行しない。

## やらないこと

- 別 workspace の相手に、確認なしで作業を依頼する
- workspace を伏せたままエージェント一覧を報告する
- 依頼先が居ないときに、別 workspace の相手で代替する
- 別 workspace に pane を足す、worktree を切る、別リポジトリで自分が作業を始める（ユーザーの依頼がある時を除く。チームでの作業を頼まれたリーダーが、teammate に `route --worktree` で worktree を用意するのは依頼に含む）
- 自分で割る pane を配置表の外に置く。Agent teams の teammate は Claude Code が並べるので対象外
- 自分が作っていない pane / tab / workspace を閉じる
- `herdr server stop` を実行する（セッション全体とその中のプロセスが落ちる）
- 相手の承認ダイアログや信頼確認に自分で答える
