#!/usr/bin/env bash
# ==============================================================================
# Git hooks セットアップ
# ==============================================================================
# scripts/git-hooks/ 配下のフックを .git/hooks/ にシンボリックリンクする。
#   bash scripts/setup-git-hooks.sh
# ==============================================================================

set -euo pipefail

if ! git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    echo "[WARN] Git リポジトリではありません。スキップします。"
    exit 0
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
HOOKS_SRC="$REPO_ROOT/scripts/git-hooks"
HOOKS_DST="$(cd "$REPO_ROOT" && cd "$(git rev-parse --git-path hooks)" 2> /dev/null && pwd || true)"

if [ ! -d "$HOOKS_SRC" ]; then
    echo "[WARN] $HOOKS_SRC が見つかりません。スキップします。"
    exit 0
fi

if [ -z "$HOOKS_DST" ] || [ ! -d "$HOOKS_DST" ]; then
    echo "[WARN] hooks ディレクトリが見つかりません。スキップします。"
    exit 0
fi

for hook in "$HOOKS_SRC"/*; do
    [ -f "$hook" ] || continue
    name="$(basename "$hook")"
    chmod +x "$hook"
    ln -sf "$hook" "$HOOKS_DST/$name"
    echo "[OK] $name -> $hook"
done
