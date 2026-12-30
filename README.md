# dotfiles

AIエージェント向けの構成ガイド: [`AGENTS.md`](AGENTS.md)

## インストール

必要なツールは `dotfiles/Brewfile` から一括でインストールする。

```bash
brew bundle --file dotfiles/Brewfile

# 必要に応じて
./link.sh

or

./unlink.sh
```

`link.sh`/`unlink.sh` は `scripts/` ディレクトリ内で実行する。

- `link.sh` は、リンクを作る場所に実ファイルか実ディレクトリがあれば `<元の名前>.bak.<YYYYmmdd-HHMMSS>` へ退避してからリンクする
- `unlink.sh` は、このリポジトリを指すシンボリックリンクだけを削除する

### Brewfile運用ルール

- `brew bundle` は `dotfiles/Brewfile` に記載されたものを追加・更新するだけで、Brewfileにない既存パッケージは削除しない
- `brew bundle --cleanup` を使うと、Brewfileにないものは削除対象になる
- そのため、ベースはBrewfileで管理しつつ、個別インストールも併用できる

## Git

Add includes for `.gitconfig`

```gitconfig
[include]
    path = .gitconfig.d/user.gitconfig
    path = .gitconfig.d/alias.gitconfig
```

## Zsh

Add codes for `.zshrc`

```bash
ZSHHOME="${HOME}/.zsh.d"

if [ -d $ZSHHOME -a -r $ZSHHOME -a \
     -x $ZSHHOME ]; then
    for i in $ZSHHOME/*; do
        [[ ${i##*/} = *.zsh ]] &&
            [ \( -f $i -o -h $i \) -a -r $i ] && . $i
    done
fi
```

## Obsidian

iCloudにファイルがある場合は適宜手動でリンクを作成

```sh
ln -fsn ~/dotfiles/dotfiles/.obsidian.vimrc ~/Library/Mobile\ Documents/iCloud\~md\~obsidian/Documents/Brain/.obsidian.vimrc
```

```sh
unlink ~/Library/Mobile\ Documents/iCloud\~md\~obsidian/Documents/Brain/.obsidian.vimrc
```

## NeoVim

### LazyVim

LazyVimを使用するにあたり以下のコマンドのインストールが必要

- ripgrep
- lazygit

上記は `dotfiles/Brewfile` に含まれるため `brew bundle` で導入される。

### lazygitの英語化

lazygitの設定ファイルに以下を追加する
`lazygit --print-config-dir`

`config.yml`

```config
gui:
  language: 'en'
```

## ツールのインストール

ターミナル上で使用するツールは `dotfiles/Brewfile` からまとめて導入する。

## Tmuxの設定

tmux設定は `dotfiles/tmux/` 配下で管理している。

- メイン設定: `dotfiles/tmux/tmux.conf`
- 補助スクリプト: `dotfiles/tmux/edit_scrollback.sh`

### [Tmux Plugin Manager](https://github.com/tmux-plugins/tpm)のインストール

- 新しい環境をセットアップする際は、`tpm` のインストールを忘れないこと。
- 具体的な手順は公式READMEを参照する: https://github.com/tmux-plugins/tpm

## Codex

`dotfiles/Brewfile` に cask として含まれているため `brew bundle` で導入される。

エージェント用の読み取り専用ラッパーはリポジトリ内の `dotfiles/bin/agent` で管理する。

- `agent-rg`: `rg --pre` を禁止した検索用ラッパー
- `agent-find`: `find -delete` / `-exec` 系を禁止した列挙用ラッパー

`scripts/link.sh` 実行後に `DOTFILES_ROOT` 環境変数を自動設定し、`~/.local/bin` と `$DOTFILES_ROOT/bin/agent` が PATH に入るよう zsh / fish を設定している。
`DOTFILES_ROOT` はリンクされたシェル設定ファイルの実体パスから自動で解決するため、リポジトリの配置場所に依存しない。

## claude code

claude codeはネイティブインストールを公式が推奨している

```sh
curl -fsSL https://claude.ai/install.sh | bash
```

### 設定の2層構成

Claude 自身による設定の書き込み（`/config`、「常に許可」、`/auto-mode-setup`）は**すべて `~/.claude/settings.json`（userSettings）に行く**。
ここを公開リポジトリへのシンボリックリンクにすると、環境固有の設定がそのままリポジトリへ流れ込むため、共有設定とマシンローカル設定を分離している。

| 層 | 実体 | 用途 |
| --- | --- | --- |
| 共有 | `dotfiles/claude/settings.shared.json`（リポジトリ管理） | 全マシン共通。`env` / `permissions` / `statusLine` / `theme` / `editorMode` など |
| ローカル | `~/.claude/settings.json`（実ファイル、リンクしない） | そのマシン限定。`autoMode` / `enabledPlugins` / `extraKnownMarketplaces` / 通知設定と Claude が書き込んだ設定 |

以下は環境・端末ごとに差が出るため共有しない。

- `enabledPlugins` / `extraKnownMarketplaces` — 導入プラグインはマシンごとに異なる
- `inputNeededNotifEnabled` / `agentPushNotifEnabled` — `/config` の Notifications（プッシュ通知）。アカウント・端末に紐づくうえ `/config` の書き込み先がローカル層なので、共有側に置くとトグルするたび食い違う

共有設定は `--settings` フラグ（flagSettings）で渡す。シェル関数がラッパーになっている。

- fish: `dotfiles/fish/functions/claude.fish`
- zsh: `dotfiles/zsh.d/05_claude.zsh`

どちらも `$DOTFILES_ROOT/claude/settings.shared.json` を絶対パスで渡す（`--settings` はチルダ展開しないため）。
Claude Code の Bash ツールは zsh のスナップショットを経由するので、zsh 関数はツール内の `claude` 呼び出しにも効く。

マージ挙動:

- `permissions.allow` / `deny` / `ask` は全層の**和集合**
- 判定は behavior 優先（`deny` > `ask` > `allow`）で、層の優先度は関与しない。つまり**共有側の `deny` はローカルの `allow` では外せない**（外れないガードレール）
- `autoMode` は userSettings / flagSettings / policySettings からのみ読まれる

### 共有側に書いたスカラーは固定される

レイヤーの優先度は低い順に userSettings < projectSettings < localSettings < flagSettings < policySettings である。
つまり flagSettings は projectSettings より上にあり、**共有ファイルに書いたスカラー値はプロジェクトの `.claude/settings.json` からも上書きできない**。

| キー | 種類 | プロジェクト側から上書き |
| --- | --- | --- |
| `permissions.allow` / `deny` / `ask` | 配列 | 可能。全層の和集合なのでリポジトリ固有のルールを足せる |
| `theme` / `editorMode` / `tui` / `outputStyle` / `language` | スカラー | 不可 |
| `env` | オブジェクト | 部分的に可能。キー単位でマージされ、衝突したキーだけ高優先レイヤーが勝つ |

そのため**共有側のスカラーは「全マシン・全リポジトリで固定したいもの」に限る**。
リポジトリごとに方針が分かれうるキーは共有に書かない。
書かなければ flagSettings は何も主張せず、下の層がそのまま効く。

`attribution`（commit/PRの署名を制御するキー。非推奨の `includeCoAuthoredBy` の後継）がこれに該当する。
リポジトリによって署名方針が分かれるため共有側には置かず、userSettings の個人既定をプロジェクト設定が上書きできる形にしている。

`env` がキー単位のマージであることは実測で確認した。
projectSettings に `PROJ_ONLY` と `BOTH_KEY`、flagSettings に `FLAG_ONLY` と `BOTH_KEY` を置いて起動したところ、3キーすべてが存在し `BOTH_KEY` だけ flagSettings の値になった。
共有側の `env.EDITOR` がプロジェクト固有の env を潰す心配はない。

### 起動経路とラッパーの適用範囲

**ラッパーが効くのはターミナルから `claude` を起動した場合だけ。**
Claude Desktop アプリはエージェントをアプリ内の node サービスで動かしており、対話シェル経由で `claude` を起動しない（`ps` を見ても `claude` CLI のプロセスが存在しない）。
そのため fish / zsh 関数は呼ばれず、**flagSettings の共有設定は読まれない**。

| 起動経路 | userSettings（ローカル） | flagSettings（共有） |
| --- | --- | --- |
| ターミナルから `claude` | ✅ | ✅ |
| Claude Desktop アプリ | ✅ | ❌ |

確認方法は、共有側で deny しているコマンドを実行してみるのが早い。

```sh
rg --version   # 共有レイヤーが効いていれば拒否される
```

### 権限判断の主体

上記の非対称性があるため、**権限の判断は `permissions` ではなく `autoMode` に寄せる**。
`autoMode` は userSettings に置かれ、どの起動経路でも読まれる層だからである。

| 層 | 中身 | 役割 |
| --- | --- | --- |
| ローカル userSettings | `autoMode` | 権限判断の主体。全経路で効く |
| 共有 flagSettings | `permissions.allow` | ターミナルでのプロンプト削減。効かなくても危険側に倒れない |

`allow` リストは安全のためではなく確認回数を減らすためのものなので、デスクトップアプリで効かなくても失われるのは手数だけになる。

`autoMode` のデフォルト environment には「認証情報・個人データ・機密を含むあらゆるファイル」というキャッチオールがあるため、`.env` や `~/.ssh` の読み取りは分類器側でカバーされる。
一方 `Bash(rg:*)` / `Bash(find:*)` の deny は安全性ではなく「`agent-rg` / `agent-find` を使う」という運用規約の強制であり、分類器はこれを知らない。
強制したい場合は `/auto-mode-setup` 後に `autoMode.soft_deny` へ追記する（hard deny より一段緩い）。

**どうしてもアプリ側で効かせたい権限があれば、ローカル設定に重複して書けばよい。**
userSettings にも `permissions` は書けるので、共有側と二重に持たせれば全経路で効く。

### アプリでも効かせたい設定の二重化

共有ファイルのキーはデスクトップアプリでは1つも効かない。
ただし大半は TUI 前提の設定で、アプリには自前の UI があるため気にしなくてよい。

| キー | アプリでの扱い |
| --- | --- |
| `theme` / `editorMode` / `tui` / `statusLine` / `env.EDITOR` | 不要。TUI の見た目とターミナル前提の設定 |
| `outputStyle` / `language` | **要二重化**。応答の口調・言語はアプリでも効かせたい |
| `attribution` | 共有側に無いので二重化ではなく userSettings が唯一の置き場になる |
| `permissions` | 二重化しない。片方だけ更新したときに気づけないため、アプリ側は autoMode に委ねる |

スカラー値なので、両層に同じ値があっても衝突しない。
ドリフトしても実害がないキーだけを二重化の対象にしている。

### 初回セットアップ

```sh
# 1. ~/.claude/settings.json をリンクではなく実ファイルにする
unlink ~/.claude/settings.json 2>/dev/null
printf '{}\n' > ~/.claude/settings.json

# 2. 新しいシェルを開いてラッパーを読み込ませる

# 3. そのマシン固有の autoMode を生成する（権限判断の主体なので必須）
#    Claude Code 内で /auto-mode-setup を実行
```

手順1で作った `~/.claude/settings.json` には以下を入れておく。

```json
{
  "attribution": {
    "commit": "Co-Authored-By: Claude <noreply@anthropic.com>",
    "pr": ""
  },
  "outputStyle": "focus",
  "language": "japanese"
}
```

`outputStyle` と `language` はデスクトップアプリ用の二重化である。
`attribution` は共有側に置いていないため、ここが個人既定の唯一の置き場になる。
方針のあるリポジトリでは `.claude/settings.json` 側が勝つ。
`attribution.commit` はコミットのトレーラーを固定文言に簡素化し、モデル名（Sonnet 5 / Opus 5 等）を含めない。
`attribution.pr` は空文字にして PR 本文のフッターを出さない。
非推奨の `includeCoAuthoredBy` は使わない。

手順3はデスクトップアプリしか使わない場合でも必要。むしろそちらでは autoMode が唯一の判断材料になる。

`/auto-mode-setup` で生成された内容に特定リポジトリ名が焼き込まれていないか目視で確認する。
dotfiles は全プロジェクト共通の設定であり、固定値の `autoMode.environment` はデフォルトの自己適応型判定（public/private の判定など）を壊す。

**共有設定に `autoMode` を入れてはいけない。** 環境固有の内容が全マシンに伝播する。

### 注意

ラッパー（`claude.fish` / `05_claude.zsh`）を変更したら **Claude Code の再起動が必要**。
Bash ツールが参照するシェルスナップショットはセッション開始時に取得されるため、起動中のセッションには反映されない。

`--settings` は UI 上読み取り専用になる。`/permissions` で共有側のルールを編集しようとすると「This rule comes from a read-only source」と表示される。
「常に許可」で追加した権限は必ず userSettings（ローカル）に入るため、全マシンで共有したい場合は `settings.shared.json` へ手で移す。

## mise

`dotfiles/Brewfile` に含まれているため `brew bundle` で導入される。

pnpm global bin は `PNPM_HOME`、package store は `~/.config/pnpm/rc` の `store-dir=${HOME}/.local/share/pnpm/store` で管理する。

## Python仮想環境

`uv` で管理する。

## launchd（LaunchAgent）

このリポジトリは LaunchAgent の plist を持たず、Label と定義の在り処の一覧だけを載せる。
plist はジョブを定義した側の生成物か手書きの写しで、ここへ置くと元の定義と二重管理になり、元を変えたときにこちらが黙って古くなるからである。
また plist はこのマシン固有の絶対パスを含むので、`link.sh` で全マシンへ一律に配る対象に向かない。

vivarium（`~/vivarium` 配下に並ぶ個人用リポジトリ群）の側で定義している LaunchAgent は次のとおり。

| Label | 何をするか | 起動時刻 | 定義と据え付け手順の在り処 |
|---|---|---|---|
| `com.vivarium.routine` | 退避置き場の焼却、`git gc`、一括 push を順に回す | 毎日 22:30 | `~/vivarium/fermentary/tools/routine.sh`（`viv routine plist` が plist を生成する）と `~/vivarium/fermentary/tools/README.md`「ホストの定期実行」節 |
| `dev.daiki.obsidian-daily` | Obsidian の vault `Brain` にデイリーノートを作る | 毎日 6:00 | `~/vivarium/formicary/kb/20260721-obsidian-cli-daily-note.md`「定期実行（launchd）」節（手書きの plist を本文に載せている） |

登録状態の確認と取り外しは Label を指して叩く（fish）。

```fish
launchctl print gui/(id -u)/com.vivarium.routine
launchctl bootout gui/(id -u)/com.vivarium.routine
```

plist を書き換えたら `bootout` してから `bootstrap` し直す。
launchd は読み込み済みの定義を持ち続け、ファイルの変更を検知しないからである。
