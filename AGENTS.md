# dotfiles

この Mac（nix-darwin・home-manager・devbox・mise）を宣言するリポジトリ。入れる・消す・設定を変えるときは dotfiles スキル、コミットと push は dotfiles-sync スキルに従う。

## 公開リポジトリ

- 勤務先の名前・非公開のリポジトリ・社内のホスト名・`/Users/<名前>` のような絶対パスを書かない。パスは `$HOME`・`~`・`$DOTFILES` で書く
- `.githooks/` に止められたら `--no-verify` で外さず、その内容をリポジトリの外（`~/.claude/settings.private.json` など）に移す

## 変えるとき

- nixpkgs のパッケージ名、home-manager・nix-darwin のオプションは、記憶で書かずに MCP の nixos で調べる
- 新しいファイルは `git add` するまで Nix から見えない
- `bin/dotfiles-*` には shebang が無い。`DOTFILES` などの変数は `nix/darwin.nix` が先頭に足し、shellcheck はビルドで走る
- `flake.nix` でコミットに固定したプラグインは、claude-plugins-official に載っているコミットに合わせる。単独で上げない
- コメントは英語、人に見せるメッセージは日本語で書く
- `README.md` の「何をどこに入れるか」は dotfiles スキルが読む。見出しを変えない。人がする手順や構成が変わったら README も直す

## 確かめる

- `nix flake check`（テスト・shellcheck）と `nix build .#darwinConfigurations.$DOTFILES_HOST.system`（ビルド）を通す
- シェルスクリプトの振る舞いを変えたら `tests/` にテストを足す
- 適用（`nh darwin switch -H $DOTFILES_HOST`）は sudo が要るので、ユーザーに頼む
