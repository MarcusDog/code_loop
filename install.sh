#!/usr/bin/env bash
#===============================================================================
# install.sh - code-loop installation and dependency checker
#===============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'

info()  { echo -e "${BLUE}[INFO]${NC} $1"; }
ok()    { echo -e "${GREEN}[OK]${NC} $1"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $1"; }
fail()  { echo -e "${RED}[FAIL]${NC} $1"; }

echo ""
echo -e "${GREEN}code-loop v2.0 - Installation${NC}"
echo "==============================="
echo ""

# Check bash version
info "Checking bash version..."
if [[ "${BASH_VERSINFO[0]}" -ge 4 ]]; then
    ok "bash ${BASH_VERSION}"
else
    fail "bash 4+ required (found ${BASH_VERSION})"
fi

# Check required tools
for tool in jq timeout stat; do
    if command -v "$tool" &>/dev/null; then
        ok "$tool found"
    else
        warn "$tool not found (some features may be limited)"
    fi
done

# Check engines
echo ""
info "Checking available engines..."

if command -v opencode &>/dev/null; then
    ok "opencode CLI found: $(opencode --version 2>/dev/null || echo 'version unknown')"
else
    warn "opencode CLI not found (install from: https://github.com/opencode-ai/opencode)"
fi

if command -v claude &>/dev/null; then
    ok "claude CLI found: $(claude --version 2>/dev/null || echo 'version unknown')"
else
    warn "claude CLI not found (install from: npm install -g @anthropic-ai/claude-code)"
fi

# Check Python for dashboard
echo ""
info "Checking dashboard dependencies..."

if command -v python3 &>/dev/null; then
    ok "python3 found: $(python3 --version 2>/dev/null)"

    if python3 -c "import fastapi" 2>/dev/null; then
        ok "fastapi installed"
    else
        warn "fastapi not installed"
        echo -n "  Install dashboard dependencies? [y/N]: "
        read -r install_deps
        if [[ "$install_deps" =~ ^[Yy]$ ]]; then
            pip3 install -r "${SCRIPT_DIR}/dashboard/requirements.txt"
            ok "Dashboard dependencies installed"
        fi
    fi
else
    warn "python3 not found (dashboard feature unavailable)"
fi

# Set permissions
echo ""
info "Setting permissions..."
chmod +x "${SCRIPT_DIR}/code-loop"
chmod +x "${SCRIPT_DIR}/install.sh"
ok "Permissions set"

# Create symlink
echo ""
info "Creating symlink..."
if [[ -w /usr/local/bin ]]; then
    ln -sf "${SCRIPT_DIR}/code-loop" /usr/local/bin/code-loop
    ok "Symlink created: /usr/local/bin/code-loop"
else
    warn "Cannot write to /usr/local/bin (run with sudo for system-wide install)"
    echo "  Alternative: add to PATH:"
    echo "    export PATH=\"${SCRIPT_DIR}:\$PATH\""
fi

# Create runs directory
mkdir -p "${SCRIPT_DIR}/runs"
ok "Runs directory ready"

echo ""
echo -e "${GREEN}Installation complete!${NC}"
echo ""
echo "Quick start:"
echo "  # Test connection"
echo "  code-loop -e claude --test-connection"
echo "  code-loop -e opencode -m nvidia/moonshotai/kimi-k2.5 --test-connection"
echo ""
echo "  # Run with Claude"
echo "  code-loop -w ./myproject -r 'optimize code' -e claude --continuous --dashboard"
echo ""
echo "  # Run with opencode"
echo "  code-loop -w ./myproject -r requirements.txt -e opencode -a -n 10"
echo ""
