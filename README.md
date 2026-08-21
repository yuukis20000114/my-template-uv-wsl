# my-template-uv-wsl

WSL2上で **コンテナを使わず** Python開発環境を素早く立ち上げるためのテンプレートです。
パッケージ管理は [uv](https://github.com/astral-sh/uv)、AI開発支援は [Claude Code](https://docs.anthropic.com/claude-code) と [Codex CLI](https://openai.com/index/codex/) を使います。

Docker前提の [my-template-uv](https://github.com/yuukis20000114/my-template-uv) から派生したテンプレートです。
WSLではGPUがホスト側ドライバ経由でそのまま見えるため、コンテナを挟まずに環境の作成と削除ができます。

## 特徴

- **コンテナ不要**: `uv sync` だけで環境が立ち上がり、`.venv` を消すだけで環境が消える
- **GPU 利用可**: WSL2のパススルーにより `nvidia-smi` とCUDA版wheelがそのまま動く
- **高速パッケージ管理**: uvによる依存解決と仮想環境の管理
- **AI 開発支援**: Claude CodeとCodex CLIのデュアルエージェント構成、MCPサーバー 4種
- **空テンプレート**: MLライブラリは持たず、プロジェクトごとに `uv add` で追加する
- **日本語対応**: textlintによる技術文書の校正

## 前提条件

| 種別 | 要件 | 備考 |
| --- | --- | --- |
| OS | WSL2（Ubuntu 22.04 以降を推奨） | Linux ファイルシステム上に配置する |
| Python | uv が管理する Python 3.12 以上 | `.python-version` で固定 |
| Node.js | 20 以上 | MCP サーバーと Codex CLI に必要 |
| GPU（任意） | Windows 側の NVIDIA ドライバ | WSL 側に CUDA ドライバは入れない |

### ホスト側ツールの導入

一度だけ実行すれば、以降のプロジェクトでも共有できます。

```bash
# uv
curl -LsSf https://astral.sh/uv/install.sh | sh

# Claude Code
curl -fsSL https://claude.ai/install.sh | bash

# Node.js（sudo が使えない場合は tarball を ~/.local へ展開する）
mkdir -p ~/.local/lib/nodejs ~/.local/bin
curl -fsSL https://nodejs.org/dist/v24.19.0/node-v24.19.0-linux-x64.tar.xz \
  | tar -xJ -C ~/.local/lib/nodejs
ln -sfn ~/.local/lib/nodejs/node-v24.19.0-linux-x64 ~/.local/lib/nodejs/current
for b in node npm npx; do ln -sfn ~/.local/lib/nodejs/current/bin/$b ~/.local/bin/$b; done
npm config set prefix ~/.local

# Codex CLI と textlint
npm install -g @openai/codex
npm install -g textlint textlint-rule-preset-ja-technical-writing \
  textlint-rule-preset-jtf-style textlint-rule-prh

# Playwright のブラウザ
npx playwright install chromium
```

`~/.local/bin` にPATHが通っていることを確認してください。

## 環境の立ち上げ

```bash
# 1. テンプレートを取得する
git clone <your-repo-url> my-project
cd my-project

# 2. 環境変数ファイルを用意する
cp .env.example .env

# 3. 仮想環境を作成して依存を同期する
uv sync

# 4. Git hooks を有効にする（pre-commit で ruff が走る）
bash scripts/setup-git-hooks.sh

# 5. 環境の状態を確認する
bash scripts/check-env.sh
uv run python src/check_gpu.py
```

AI CLIの認証は初回のみ必要です。

```bash
claude          # 起動して認証する
codex login     # Codex の認証
claude mcp list # MCP サーバーの疎通確認
```

## 環境の削除

コンテナやボリュームが存在しないため、削除はファイルの削除だけで完結します。

```bash
# プロジェクトの仮想環境とキャッシュを削除する
rm -rf .venv .ruff_cache
find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null

# 再構築する
uv sync
```

ホスト側のキャッシュまで消す場合は次を実行します。

```bash
uv cache clean                  # uv のダウンロードキャッシュ
rm -rf ~/.cache/ms-playwright   # Playwright のブラウザ
```

## ディレクトリ構造

```
.
├── pyproject.toml        # 依存関係と ruff の設定
├── uv.lock               # 依存関係のロックファイル
├── .python-version       # uv が使う Python バージョン
├── .mcp.json             # MCP サーバー設定
├── .claude/settings.json # Claude Code の権限設定
├── .textlintrc.json      # textlint 設定
├── CLAUDE.md             # Claude Code 用プロジェクト説明
├── AGENTS.md             # Codex 用プロジェクト設定
├── scripts/
│   ├── check-env.sh      # WSL 環境の状態チェック
│   ├── codex.sh          # Codex CLI ラッパー
│   ├── setup-git-hooks.sh
│   └── git-hooks/pre-commit
├── src/                  # ソースコード
│   └── check_gpu.py      # GPU 確認スクリプト
├── notebooks/            # Jupyter Notebook
├── inputs/               # 入力データ
└── outputs/              # 出力データ
```

`inputs/`、`outputs/`、`notebooks/` の中身はREADMEとサンプルを除いてGit管理外です。

## パッケージの追加

```bash
uv add package_name            # 依存の追加
uv add --dev pytest            # 開発依存の追加
uv sync                        # ロックファイルから同期
uv run python src/check_gpu.py # 仮想環境内で実行
```

GPU向けのwheelはindexを指定します。

```bash
uv add torch --index https://download.pytorch.org/whl/cu126
```

## コード品質

[ruff](https://github.com/astral-sh/ruff) をlintとフォーマットに使います。
`pre-commit` フックがステージ済みのPythonファイルを自動で検査します。

```bash
uv run ruff check .        # lint
uv run ruff check --fix .  # 自動修正
uv run ruff format .       # フォーマット
```

## Jupyter Lab

```bash
uv run jupyter lab
```

ブラウザはWindows側で開きます。WSLのポートは自動転送されます。

## Claude Code と Codex CLI

両ツールを対等に使います。

| MCP サーバー | 用途 | 実行方法 |
| --- | --- | --- |
| textlint | 日本語テキスト校正 | npx |
| serena | セマンティックコード解析 | uvx |
| context7 | 最新ライブラリドキュメント取得 | npx |
| playwright | ブラウザ自動化 | npx |

```bash
# Codex によるレビュー
bash scripts/codex.sh                      # main との差分をレビュー
bash scripts/codex.sh --file src/app.py    # 特定ファイルをレビュー
bash scripts/codex.sh --task "タスクの説明"  # タスク実行
```

WSLではサンドボックスが利用できるため、Codexは `workspace-write` で動作します。

## 日本語テキスト校正

```bash
npx textlint README.md
npx textlint --fix README.md
```

## トラブルシューティング

### GPU が認識されない

```bash
nvidia-smi                     # Windows 側ドライバの疎通確認
uv run python src/check_gpu.py
```

`nvidia-smi` が動かない場合はWindows側のNVIDIAドライバを更新してください。
WSL内にCUDAドライバを入れる必要はありません。

### MCP サーバーが接続できない

```bash
node --version    # Node.js が PATH にあるか
claude mcp list   # 各サーバーの状態
claude --mcp-debug
```

### 依存関係が壊れた

```bash
rm -rf .venv
uv sync
```

## ライセンス

[MIT](LICENSE)
