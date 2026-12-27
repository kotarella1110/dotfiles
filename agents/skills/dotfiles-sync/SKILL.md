---
name: dotfiles-sync
description: この Mac と dotfiles（$DOTFILES）とリモートのずれをなくす時に使う。別の Mac で push された変更を取り込んで適用し、宣言の外に入ったものを宣言に移し、作業ツリーの変更を 1 コミット 1 変更でコミットし、確認を取ってから push する手順を含む。「dotfiles を同期して」「dotfiles をコミットして」「dotfiles を push して」「dotfiles を pull して」「設定の変更を残して」、起動時のフックが dotfiles のずれを知らせた時に使う。
---

# dotfiles-sync

この Mac での変更は、次の経路で dotfiles のリポジトリ（`$DOTFILES`）に溜まる。どれもコミットして push するまで、別の Mac には届かない。

- 作業ツリーに直接リンクしたファイルを、アプリやエージェントが書き換える（Claude Code の CLAUDE.md やスキル、VS Code の設定、Karabiner、herdr など）
- `devbox global add` や `mise use -g` が、リポジトリの `devbox/` や `mise/` を書き換える
- 宣言の外に入れたもの（`dotfiles-doctor` が見つける）

判断の要らない部分（数える・取り込む・反映する・push する）は、`dotfiles-sync` コマンドがする。人が手で実行しても同じことができる。このスキルは、判断の要る部分（公開してよいか、コミットの分け方とメッセージ）を足したもの。

Claude Code の `~/.claude/settings.json` の変更は、フックと適用が `~/.claude/settings.private.json`（リポジトリの外）に書き戻す。リポジトリには入らないので、ここでは扱わない。

別の Mac で push された変更は、取り込んで適用するまで、この Mac には入らない。

## 手順

1. `dotfiles-sync pull` で、別の Mac で push された変更を取り込む。devbox と mise には反映される。適用が要ると出たら、ユーザーに頼む（sudo が要る）。衝突で止まったら、解決のしかたをユーザーに聞く。devbox や適用が「7 日たっていない」で止まったら、その一覧と、あと何日かを伝える。`dotfiles-lock-age allow` で通すのは、ユーザーが急ぐと言ったときだけ
2. `dotfiles-doctor` を実行する。指摘があれば、dotfiles スキルに従って宣言に移すか、消すかをユーザーに聞く
3. `git -C "$DOTFILES" status` と `git -C "$DOTFILES" diff` で変更を読む。ユーザーが自分で書きかけている変更かもしれないものは、コミットしてよいか先に聞く
4. 公開してよい内容かを確かめる。会社の名前、非公開のリポジトリ、社内のホスト名、`/Users/<名前>` のような絶対パス、トークンが入っていたら、コミットせずに `settings.private.json` などリポジトリの外に移す
5. Nix のファイルが変わっていたら、`nix flake check` と `nix build .#darwinConfigurations.$DOTFILES_HOST.system` で、テストとビルドが通るかを確かめる
6. 1 コミット 1 変更でコミットする。メッセージは日本語の Conventional Commits で、本文になぜ変えたかを書く。理由が差分から分からないときは、推測で書かずにユーザーに聞く
7. `dotfiles-sync push` で push するコミットの一覧を出し、ユーザーに確かめてから `dotfiles-sync push --yes` で push する

`dotfiles-sync push` は、main ブランチ以外からは push しない。リモートが先に進んでいたら止まるので、手順 1 からやり直す。force push はしない。pre-commit のフック（`.githooks/pre-commit`）が公開してはいけない語で止めたら、`--no-verify` で通さず、その内容をリポジトリの外に移す。
