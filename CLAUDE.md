# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

WSL2上でコンテナを使わずに動かすPython開発環境テンプレート。uvでパッケージを管理し、
Claude CodeとCodex CLIをデュアルエージェントとして併用する。MLライブラリを持たない空テンプレートであり、
必要なものは `uv add` で追加する。

**重要:** この環境にはDocker / docker composeは使わない。プロセスはすべてWSLのホスト上で直接動く。
`/work` のようなコンテナ内パスは存在しない。パスはリポジトリルートからの相対で扱う。

## Common Commands

```bash
# 環境の立ち上げ・削除
uv sync                       # .venv を作成して依存を同期
rm -rf .venv && uv sync       # 環境の作り直し

# パッケージ管理 (uv)
uv add <package>              # 依存の追加
uv add --dev <package>        # 開発依存の追加
uv run python <script>        # 仮想環境内で実行（python 直接実行はしない）

# コード品質 (ruff)
uv run ruff check .           # lint
uv run ruff check --fix .     # 自動修正
uv run ruff format .          # フォーマット

# 環境確認
bash scripts/check-env.sh     # uv / Node / CLI / MCP / GPU の状態
uv run python src/check_gpu.py

# Jupyter
uv run jupyter lab

# クリーンアップ
find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null
```

## Project Structure

- `src/` - Pythonソースコード
- `notebooks/` - Jupyter Notebook
- `inputs/` - 入力データ（Git管理外）
- `outputs/` - 出力データ（Git管理外）
- `scripts/` - 環境チェックとユーティリティ

## Configuration Files

- `pyproject.toml` - 依存関係とruff設定
- `.python-version` - uvが使うPythonバージョン
- `.mcp.json` - MCPサーバー設定
- `.textlintrc.json` - 日本語校正ルール
- `AGENTS.md` - Codex用プロジェクト設定

## Environment Notes (WSL)

- GPUはWindows側のNVIDIAドライバをWSL2が透過的に見せている。WSL内にCUDAドライバは入れない。
- Node.jsはMCPサーバー（textlint / context7 / playwright）とCodex CLIに必要。
- `sudo` は使えない前提。ホスト側ツールは `~/.local` 配下へユーザー権限で導入する。
- プロジェクトはLinuxファイルシステム上に置く。`/mnt/c/...` はI/O性能とpermissionの問題があるため避ける。

## MCP Servers Available

| Server | Purpose | Runtime |
|--------|---------|---------|
| textlint | 日本語テキスト校正 | npx |
| serena | セマンティックコード解析 (LSP) | uvx |
| context7 | 最新ライブラリドキュメント取得 | npx |
| playwright | ブラウザ自動化 | npx |

## Code Style

- Python 3.12+ 互換
- 行長： 88文字
- lint / format: ruff（ダブルクォート、スペース4つ、LF）
- 日本語を含む文字列はRUF001-003を無効化済み

## Claude Code & Codex CLI

両ツールは対等に使う。

```bash
# レビュー
bash scripts/codex.sh                      # main との diff をレビュー
bash scripts/codex.sh --file <path>        # 特定ファイルをレビュー

# タスク実行
bash scripts/codex.sh --task "タスクの説明"

# 直接実行
codex                                       # 対話モード
codex exec --sandbox workspace-write "..."  # 非対話モード
```

WSLではサンドボックスが機能するため、`--dangerously-bypass-approvals-and-sandbox` は既定で使わない。

## Permission Policy

開発用コマンドは `Bash(*)` で自動承認される。以下は明示的に拒否する。

| Category | Denied Patterns |
|----------|----------------|
| Filesystem destruction | `rm -rf /`, `rm -rf ~`, `rm -rf /mnt/*`, `dd`, `mkfs` |
| System control | `shutdown`, `reboot`, `halt`, `poweroff` |
| WSL control | `wsl.exe --unregister`, `wsl.exe --shutdown` |
| Privilege escalation | `sudo` |
| Destructive git | `push --force`, `push -f`, `reset --hard` |
| Network commands | `curl`, `wget`（都度確認） |

MCPツール（textlint, serena, context7, playwright）は自動承認される。
