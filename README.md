# dotfiles

Apple シリコンの Mac の環境を、このリポジトリに書いて管理する。アプリ・コマンド・言語・シェルや git の設定・macOS の設定・Claude Code の設定まで入っていて、新しい Mac でも 1 行のコマンドで同じ環境を作り直せる。

自分の Mac のために作っている。そのまま使うより、読んで使えるところを持っていくほうが向いている（下の「フォークして使う人へ」）。

## 特徴

- **1 行で入る**：新しい Mac で 1 行実行すれば、パスワードの入力と 2 回の手作業のほかは自動で進む。途中で止まっても、同じ 1 行で続きから進む
- **入れたものはすべて書いておく**：`brew install` などで直接入れたものは、適用が止めるか `dotfiles-doctor` が見つける。Claude Code が直接入れようとしても、フックが止める
- **公開から 7 日たっていない版は入れない**：乗っ取られた上流が仕込んだ版は、たいてい数日で見つかって消される。それを待つ
- **公開できないものは 1Password に置く**：勤務先に関わる設定はリポジトリの外に置き、1Password に保存して、新しい Mac で取り出す。公開してはいけない語は、git のフックがコミットと push の前に止める
- **エージェントも同じ決まりで動く**：Claude Code などが従う指示とスキルも、このリポジトリにある

## 使っている道具

| 道具 | 受け持つもの |
|---|---|
| nix-darwin・home-manager | Mac 本体の設定、設定ファイルまで管理したい道具（git・zsh など） |
| devbox | 設定の要らないコマンド |
| mise | 言語のランタイムと、プロジェクトごとに版をそろえる開発ツール |
| Homebrew | GUI アプリと、nixpkgs に無いコマンド |
| 1Password | 公開できないファイル、SSH の鍵、コミットの署名 |
| Renovate・GitHub Actions | 更新の PR と、そのテストとビルド |

## 初めて入れるとき

ターミナルで次の 1 行を実行する。

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/kotarella1110/dotfiles/main/bin/dotfiles-bootstrap)
```

途中で sudo のパスワードを何度か聞かれるほか、2 回、手で操作を求められる（Command Line Tools のインストールと、1Password へのサインインと連携の有効化）。新しい Mac なら、その Mac の名前も聞かれる。

スクリプトは次の順に進む。済んだ手順は飛ばす。

1. Command Line Tools（git など）を入れ、このリポジトリを `~/.dotfiles` に clone する（場所を変えるときは、ホームの下のパスを `DOTFILES` に指定する）
2. Homebrew と Nix を入れる（Nix は Lix のインストーラーで入れる）。この Mac が `flake.nix` の `hosts` に無ければ、聞いた名前で足す。この名前は公開されるので、自分の名前などを入れない
3. 適用する。すでにあるファイルは上書きせず、`.before-nix` を付けて残す
4. 1Password から公開しないファイルを取り出し、もう一度適用する
5. devbox のコマンドと mise の言語を入れ、リモートを SSH に切り替える

中身は `bin/dotfiles-bootstrap` に書いてあり、手でも同じ順に進められる。

終わったら、手で次を行う。

- Karabiner-Elements を起動し、ドライバと入力監視を許可する
- ログインする：`gh auth login`、Claude Code、Docker Desktop など
- `hosts` に足したときは、その変更をコミットして push する

## 普段の使い方

| したいこと | コマンド |
|---|---|
| 変更を適用する | `nh darwin switch -H $DOTFILES_HOST`（何が変わるかを出してから適用する。sudo は Touch ID） |
| 前の状態に戻す | `sudo darwin-rebuild switch --rollback` |
| 別の Mac とそろえる | `dotfiles-sync`（取り込み、管理の外に入ったものの検査、1Password への保存、確認つきの push。コミットは自分でする） |
| ずれだけを見る | `dotfiles-sync status` |
| 全部をいますぐ最新にする | `dotfiles-sync update`（7 日を待たない） |
| 管理の外に入ったものを探す | `dotfiles-doctor` |

ターミナルでは次も使える。

| キー・コマンド | すること |
|---|---|
| Ctrl-R | 前に打ったコマンドを探す（atuin） |
| Ctrl-T | 下にあるファイルを探して、打ちかけのコマンドに入れる（fzf） |
| `z <名前の一部>` | よく行くディレクトリに移る（zoxide） |

## 何をどこに入れるか

上から順に、当てはまるところに入れる。`brew install` などで直接入れたものは記録に残らず、別の Mac には入らない。Claude Code などのエージェントもこの表に従う。

| 入れたいもの | 入れ方 |
|---|---|
| 設定ファイルまで管理したい道具（git、zsh など） | `nix/home/tools/<道具>.nix` を足す（置くだけで読み込まれる） |
| Claude Code のプラグイン | `flake.nix` に入力として足し（`flake = false`）、`nix/home/tools/claude-plugins.nix` に 1 行。フックと `.mcp.json` を読んでから入れる |
| エージェントのスキル | 自作は `agents/skills/<名前>/`。ほかのリポジトリのものは `flake.nix` に入力として足し、`nix/home/tools/agents.nix` に 1 行 |
| gh の拡張機能 | `nix/home/tools/github.nix` に 1 行 |
| VS Code の拡張機能 | `nix/home/tools/vscode.nix` に 1 行 |
| 言語のランタイム、プロジェクトで版をそろえる開発ツール（pnpm など） | `mise use --global <道具>@<版>`（版は正確に書く） |
| コマンド（nixpkgs にあるもの） | `devbox global add <名前>` |
| GUI アプリ、nixpkgs に無いコマンド | `nix/darwin.nix` の `homebrew.casks` / `homebrew.brews` に 1 行 |
| フォント | `nix/darwin.nix` の `fonts.packages` に 1 行 |
| macOS の設定（Dock など） | `nix/macos.nix` |
| 1 台の Mac にだけ入れたいもの | `nix/hosts/<名前>.nix` |
| 公開できない Claude Code の設定 | `~/.claude/settings.private.json`（リポジトリの外。1Password に保存する） |

nixpkgs にあるかは `nix search nixpkgs <名前>` で調べる（名前が brew と違うことがある）。試すだけなら `nix shell nixpkgs#<名前>` を使い、何も残さない。新しく作ったファイルは `git add` するまで Nix から見えない。

## 更新と 7 日の待ち

Renovate が更新の PR を作り、CI がテストとビルドを確かめる。自動ではマージしない。PR を読んでマージし、`dotfiles-sync` で取り込む。

| 対象 | いつ PR が来るか | 7 日をどこで待つか |
|---|---|---|
| mise・GitHub Actions・MCP サーバー | 公開から 7 日たってから | Renovate |
| flake.lock・devbox.lock | 毎月 1〜3 日 | 公開日時が無いので、項目がこのリポジトリに入ってから 7 日たつまで、適用と `devbox global install` が止まる |

flake.lock の PR では、CI の要約（Summary）に、上流で変わったフック・スクリプト・スキルの差分が出る。読んでからマージする。

手で入れるときも、npm・pnpm・bun・uv は公開から 7 日たっていない版を入れない。

守れていないもの:

- pip・gem・cargo・Go・Composer は、悪性と分かったものを止めるだけで（Takumi Guard）、7 日は待たない
- Homebrew のアプリは版を固定できず、アプリが自分で更新する
- `dotfiles-sync update` と `dotfiles-lock-age allow` は 7 日を待たない（自分で最新にするときのため）
- GitHub のアカウントが乗っ取られると、取り込んで適用した時点でコードが動く。2FA とブランチの保護で守る

## 公開と非公開

このリポジトリは公開している。公開できないものは、次の 2 つのファイルにしてリポジトリの外に置く。

- `~/.claude/settings.private.json`：公開できない Claude Code の設定。適用のときに `settings.json` へ重ねる（配列は足し合わせる）
- `~/.config/dotfiles/private-words`：公開してはいけない語の一覧

どちらも `dotfiles-private backup` で 1Password に保存し、新しい Mac では `dotfiles-private restore` で取り出す（`dotfiles-sync` は保存までする）。

git のフック（`.githooks/`。適用すると有効になる）は、`private-words` の語を次の場所で探して止める。

- コミットの前：足した行とファイル名、コミットメッセージ
- push の前：送るすべてのコミットの作者・メッセージ・変更（rebase などでフックを通らなかったコミットもここで止まる）

## Claude Code との連携

- Claude Code の CLAUDE.md・スキル、VS Code・Karabiner・herdr などの設定は、作業ツリーに直接リンクしている。アプリが書き換えると、そのままリポジトリの変更になる
- Claude Code が `settings.json` を書き換えると、`settings.private.json` に書き戻す。フック・許可・環境変数・MCP サーバーの追加は保留にして `dotfiles-sync status` に出す。残すなら `bash ~/.claude/hooks/sync-private-settings.sh --accept`、捨てるなら `--reject`
- 起動したときに、リモートとのずれや 1Password に保存していない変更があれば知らせる
- `brew install` や `claude plugin install` などで直接入れようとすると、フックが止める
- エージェントへの指示は、どのリポジトリでも読む `agents/AGENTS.md` と、このリポジトリだけの `AGENTS.md` に分けている。入れ方は dotfiles スキル、同期は dotfiles-sync スキルにある

## 構成

```text
flake.nix            入口。Mac ごとの項目（hosts）とテスト。版は flake.lock で固定する
nix/
  darwin.nix         Mac 本体（Homebrew・フォント・bin/ のコマンド・適用前の 7 日の判定）
  macos.nix          macOS の設定
  hosts/             1 台の Mac にだけあるもの
  home/tools/        道具ごとの home-manager の設定（置くだけで読み込まれる）
devbox/  mise/       devbox と mise が読み書きする一覧
bin/                 dotfiles-* のコマンドと、GitHub の動きを待つ gh-*-listen
agents/              どのエージェントにも共通の指示と、自作のスキル
claude/              Claude Code だけの設定・指示・フック
tests/               シェルスクリプトのテスト（nix flake check で回る）
.githooks/           公開してはいけない語の検査
.github/  renovate.json5   CI と更新の PR
vscode/ herdr/ ghostty/ karabiner/ rex/ ccstatusline/ act/   それぞれのアプリの設定
AGENTS.md  .mcp.json  .claude/   このリポジトリで作業するエージェント向けの指示と道具
```

## フォークして使う人へ

フォークして、少なくとも次を自分のものに変える。

- `bin/dotfiles-bootstrap` の `repo=` と、上の 1 行の URL
- `nix/home/tools/git.nix` の名前・メールアドレス・署名の鍵
- `flake.nix` の `hosts`。bootstrap が自分の Mac の項目を足すので、`mac` の項目を消し、`.github/workflows/ci.yml` のビルドする名前も合わせる
- `nix/darwin.nix` のアプリの一覧、`.github/CODEOWNERS`

1Password に「dotfiles: claude settings.private.json」と「dotfiles: private-words」が無いと、bootstrap は取り出す手順で止まる。使わないなら、bootstrap からその手順を消す。

## ライセンス

MIT
