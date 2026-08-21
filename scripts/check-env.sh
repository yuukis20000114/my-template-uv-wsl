#!/usr/bin/env bash
# ==============================================================================
# WSL ネイティブ開発環境の状態チェック（コンテナ不使用）
# ==============================================================================
# 使用方法:
#   bash scripts/check-env.sh
#
# 何もインストールしない。足りないものがあれば導入コマンドを表示するだけ。
# ==============================================================================

set -uo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
log_ok()      { echo -e "${GREEN}[OK]${NC} $1"; }
log_warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error()   { echo -e "${RED}[NG]${NC} $1"; }

MISSING=()

echo ""
echo "=============================================="
echo " WSL 開発環境チェック"
echo "=============================================="
echo ""

# 1. WSL / OS
log_info "OS を確認しています..."
if grep -qi microsoft /proc/version 2> /dev/null; then
    log_ok "WSL: $(grep -o 'WSL[0-9]*' /proc/version | head -1 || echo detected)"
else
    log_warn "WSL 以外の Linux 環境で実行しています（動作自体は可能）"
fi
log_ok "Distro: $(. /etc/os-release && echo "$PRETTY_NAME")"
echo ""

# 2. uv / Python
log_info "uv と Python を確認しています..."
if command -v uv &> /dev/null; then
    log_ok "uv: $(uv --version)"
else
    log_error "uv が未インストール"
    MISSING+=("curl -LsSf https://astral.sh/uv/install.sh | sh")
fi

if [ -d ".venv" ]; then
    log_ok "仮想環境: .venv 作成済み（$(uv run python --version 2>/dev/null || echo 'python 実行不可')）"
else
    log_warn "仮想環境が未作成 → uv sync を実行してください"
fi
echo ""

# 3. Node.js
log_info "Node.js を確認しています..."
if command -v node &> /dev/null; then
    log_ok "Node.js: $(node --version) / npm: $(npm --version 2>/dev/null || echo 'npm なし')"
else
    log_error "Node.js が未インストール（MCP サーバーと Codex CLI に必要）"
    MISSING+=("Node.js を導入（例: nvm / nodejs.org の tarball を ~/.local へ展開）")
fi
echo ""

# 4. AI CLI
log_info "AI CLI を確認しています..."
if command -v claude &> /dev/null; then
    log_ok "Claude Code: $(claude --version)"
else
    log_error "Claude Code が未インストール"
    MISSING+=("curl -fsSL https://claude.ai/install.sh | bash")
fi

if command -v codex &> /dev/null; then
    log_ok "Codex CLI: $(codex --version)"
else
    log_warn "Codex CLI が未インストール"
    MISSING+=("npm install -g @openai/codex")
fi

if [ -d "$HOME/.codex" ] && ls "$HOME"/.codex/auth* &> /dev/null 2>&1; then
    log_ok "Codex: 認証済み"
else
    log_warn "Codex: 未認証 → codex login"
fi
echo ""

# 5. MCP / textlint
log_info "MCP と textlint を確認しています..."
if [ -f ".mcp.json" ]; then
    MCP_COUNT=$(python3 -c "import json;print(len(json.load(open('.mcp.json')).get('mcpServers',{})))" 2> /dev/null || echo "?")
    log_ok ".mcp.json: MCP サーバー ${MCP_COUNT} 件"
else
    log_warn ".mcp.json が見つかりません"
fi

if command -v textlint &> /dev/null; then
    log_ok "textlint: $(textlint --version)"
else
    log_warn "textlint が未インストール"
    MISSING+=("npm install -g textlint textlint-rule-preset-ja-technical-writing textlint-rule-preset-jtf-style textlint-rule-prh")
fi

if [ -d "$HOME/.cache/ms-playwright" ]; then
    log_ok "Playwright ブラウザ: $(ls "$HOME/.cache/ms-playwright" | tr '\n' ' ')"
else
    log_warn "Playwright ブラウザが未取得"
    MISSING+=("npx playwright install chromium")
fi
echo ""

# 6. GPU
log_info "GPU を確認しています..."
if command -v nvidia-smi &> /dev/null; then
    nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv,noheader 2> /dev/null \
        && log_ok "NVIDIA GPU: 検出（WSL2 パススルー）" \
        || log_warn "nvidia-smi はあるが GPU を検出できません"
else
    log_warn "nvidia-smi なし（GPU 非対応環境）"
fi
echo ""

# 7. .env
log_info "環境変数ファイルを確認しています..."
if [ -f ".env" ]; then
    log_ok ".env: 存在"
else
    log_warn ".env が未作成 → cp .env.example .env"
fi
echo ""

# 8. サマリー
echo "=============================================="
if [ ${#MISSING[@]} -eq 0 ]; then
    echo -e " ${GREEN}環境は整っています${NC}"
else
    echo -e " ${YELLOW}未導入の項目があります${NC}"
    echo ""
    for cmd in "${MISSING[@]}"; do
        echo "   - $cmd"
    done
fi
echo "=============================================="
echo ""
