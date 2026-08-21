#!/usr/bin/env bash
# ==============================================================================
# Codex CLI ラッパー
# ==============================================================================
# 使用方法:
#   bash scripts/codex.sh                        # main との diff をレビュー
#   bash scripts/codex.sh develop                # 任意のブランチとの差分をレビュー
#   bash scripts/codex.sh --file <path>          # 特定ファイルをレビュー
#   bash scripts/codex.sh --task "タスクの説明"    # タスクを実行
#
# WSL 上では Codex のサンドボックス（Landlock/seccomp）が利用できるため、
# 既定では workspace-write サンドボックスで実行する。
# どうしても回避が必要な場合のみ CODEX_NO_SANDBOX=1 を付けて実行する。
# ==============================================================================

set -euo pipefail

if ! command -v codex &> /dev/null; then
    echo "Error: Codex CLI がインストールされていません"
    echo "インストール: npm install -g @openai/codex"
    exit 1
fi

if [[ "${CODEX_NO_SANDBOX:-0}" == "1" ]]; then
    CODEX_OPTS=(--dangerously-bypass-approvals-and-sandbox)
else
    CODEX_OPTS=(--sandbox workspace-write)
fi

# タスク実行モード
if [[ "${1:-}" == "--task" ]]; then
    TASK="${2:?タスクの説明を指定してください}"
    codex exec "${CODEX_OPTS[@]}" "$TASK"
    exit $?
fi

# ファイルレビューモード
if [[ "${1:-}" == "--file" ]]; then
    FILE="${2:?ファイルパスを指定してください}"
    if [[ ! -f "$FILE" ]]; then
        echo "Error: ファイルが見つかりません: $FILE"
        exit 1
    fi
    INPUT=$(cat "$FILE")
    PROMPT="以下のコードをレビューしてください。バグ、セキュリティ問題、改善点を日本語で指摘してください。"
else
    # diff レビューモード
    BASE_BRANCH="${1:-main}"
    INPUT=$(git diff "$BASE_BRANCH" -- . ':(exclude)*.lock' ':(exclude)uv.lock' 2>/dev/null || git diff HEAD -- . ':(exclude)*.lock' ':(exclude)uv.lock')
    if [[ -z "$INPUT" ]]; then
        echo "差分がありません（ベース: $BASE_BRANCH）"
        exit 0
    fi
    PROMPT="以下のdiffをコードレビューしてください。バグ、セキュリティ問題、パフォーマンス、コードスタイルの観点から日本語でフィードバックしてください。"
fi

echo "$INPUT" | codex exec \
    "${CODEX_OPTS[@]}" \
    "$PROMPT"
