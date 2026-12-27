---
name: dotfiles
description: この Mac にコマンド・アプリ・フォント・言語・Claude Code のプラグインを入れる時、消す時、シェルや git などの設定を変える時、Claude Code の settings.json を変える時に使う。brew install・npm install -g・claude plugin install などで直接入れる代わりに、dotfiles（$DOTFILES）の宣言に足す手順を含む。「◯◯ 入れて」「◯◯ をインストールして」「プラグイン追加して」「設定変えて」でも使う。公開リポジトリに会社の情報を入れないための決まりと、管理の外に入ったものを探す dotfiles-doctor も含む。
---

# dotfiles

この Mac の環境は dotfiles のリポジトリ（場所は環境変数 `$DOTFILES`）で宣言して管理している（nix-darwin・home-manager・devbox・mise）。直接入れたものは記録に残らず、別の Mac に入らない。

## 何をどこに入れるか

置き場所の表は、人と同じものを使う。`$DOTFILES/README.md` の「何をどこに入れるか」を読み、上から順に当てはまるところに入れる。

nixpkgs にあるかは、dotfiles のリポジトリで作業しているなら MCP の nixos で、ほかでは `nix search nixpkgs <名前>` で調べる。名前が brew と違うことがある。試すだけなら `nix shell nixpkgs#<名前>` を使い、何も残さない。

## 手順

1. README の表で置き場所を決めて、ファイルを変える
2. Nix のファイルを変えたら、`nix flake check` と `nix build .#darwinConfigurations.$DOTFILES_HOST.system` で、テストとビルドが通るか確かめる
3. 適用はユーザーに頼む：`nh darwin switch -H $DOTFILES_HOST`（sudo が要る）
4. コミットと push は dotfiles-sync スキルに従う

Claude Code のプラグインを足す時と更新する時は、フック（`hooks/hooks.json`）・`.mcp.json`・`bin/` を読み、何を実行するかをユーザーに伝えてから入れる。どれも Claude の判断を経ずに、ユーザーの権限で動く。

## 公開リポジトリ

dotfiles は公開している。会社（勤務先）の名前・非公開のリポジトリ・社内のホスト名などは入れない。

- Claude Code の設定のうち公開できないものは `~/.claude/settings.private.json` に書く。適用のときに `settings.json` へ重ねられる（配列は足し合わせ）。リポジトリの `claude/settings.json` には書かない
- `settings.private.json` でプラグインのマーケットプレイスを足すときは、`source` を `github` か `git` にして、`ref` にコミットの SHA（40 文字）を書く。ブランチやタグのままだと、適用が止まる
- `~/.claude/settings.json` を Claude Code が書き換えると、フックが `settings.private.json` に書き戻す。公開してよい設定なら、`claude/settings.json` に移す
- `settings.private.json` を変えたら、`dotfiles-private backup` で 1Password に保存する（`dotfiles-sync` もする）
- コミットの前に、`~/.config/dotfiles/private-words` の語が入っていないかをフックが検査する。止められたら、その内容を `settings.private.json` などリポジトリの外に移す

## 管理の外に入ったものを探す

`dotfiles-doctor` を実行すると、宣言に無い Homebrew のパッケージ、`npm -g` などで入れたコマンド、Nix の外で入った Claude Code のプラグイン、`settings.json` にだけある設定を一覧にする。見つかったものは、README の表に従って宣言に移すか、ユーザーに確認して消す。
