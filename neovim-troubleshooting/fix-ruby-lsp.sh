#!/usr/bin/env bash

# ============================================================================
# Fix Ruby LSP in Neovim/LazyVim with version managers (mise/asdf/rbenv)
# ============================================================================
#
# PROBLEM:
# The ruby-lsp in Neovim fails with error:
# "Your Ruby version is X.X.X, but your Gemfile specified Y.Y.Y"
#
# ROOT CAUSE:
# - The ruby-lsp creates a "composed bundle" in .ruby-lsp/ with hardcoded paths
# - Neovim executes the LSP in a subprocess without full shell context
# - Version managers (mise/asdf/rbenv) may not detect the project
# - ALL version managers have this problem, it's not specific to mise!
#
# SOLUTION:
# 1. Clean the corrupted ruby-lsp cache
# 2. Create a wrapper that forces the correct PATH before starting the LSP
# 3. Configure Neovim to use the wrapper
#
# USAGE:
#   cd /path/to/ruby/project
#   bash ~/Projects/own/dev-toolkit/neovim-troubleshooting/fix-ruby-lsp.sh
#
# ============================================================================

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║     Ruby LSP Fix for Neovim + Version Managers           ║${NC}"
echo -e "${BLUE}║     (mise / asdf / rbenv)                                 ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}\n"

# Detect version manager
VERSION_MANAGER="unknown"
if command -v mise &> /dev/null; then
  VERSION_MANAGER="mise"
elif command -v asdf &> /dev/null; then
  VERSION_MANAGER="asdf"
elif command -v rbenv &> /dev/null; then
  VERSION_MANAGER="rbenv"
fi

echo -e "${BLUE}🔧 Detected version manager:${NC} ${VERSION_MANAGER}\n"

# Check if we're in a Ruby project
if [ ! -f "Gemfile" ]; then
  echo -e "${RED}❌ ERROR: No Gemfile found.${NC}"
  echo -e "${YELLOW}Run this script from the Ruby project root directory.${NC}"
  exit 1
fi

PROJECT_NAME=$(basename "$(pwd)")
echo -e "${BLUE}📁 Project:${NC} ${PROJECT_NAME}"
echo -e "${BLUE}📂 Path:${NC} $(pwd)\n"

# Get expected Ruby version from Gemfile
EXPECTED_RUBY=$(grep "^ruby" Gemfile | grep -o "[0-9]\+\.[0-9]\+\.[0-9]\+" || echo "unknown")
echo -e "${YELLOW}📌 Expected Ruby version (from Gemfile):${NC} ${EXPECTED_RUBY}"

# Get current Ruby version
if command -v ruby &> /dev/null; then
  CURRENT_RUBY=$(ruby --version | grep -o "[0-9]\+\.[0-9]\+\.[0-9]\+" | head -1)
  RUBY_PATH=$(which ruby)
  echo -e "${YELLOW}📌 Current Ruby version:${NC} ${CURRENT_RUBY}"
  echo -e "${YELLOW}📌 Ruby path:${NC} ${RUBY_PATH}\n"

  if [ "$EXPECTED_RUBY" != "$CURRENT_RUBY" ] && [ "$EXPECTED_RUBY" != "unknown" ]; then
    echo -e "${RED}⚠️  WARNING: Ruby version mismatch!${NC}"
    echo -e "   Expected: ${EXPECTED_RUBY}"
    echo -e "   Current:  ${CURRENT_RUBY}\n"
    echo -e "${YELLOW}This will likely cause LSP errors!${NC}\n"
  fi
else
  echo -e "${RED}❌ ERROR: Ruby not found in PATH${NC}"
  exit 1
fi

# Step 1: Clean ruby-lsp cache
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Step 1: Cleaning ruby-lsp cache...${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

if [ -d ".ruby-lsp" ]; then
  echo -e "${YELLOW}Found cached ruby-lsp directory:${NC}"
  ls -lah .ruby-lsp/ | head -5
  echo ""
  rm -rf .ruby-lsp
  echo -e "${GREEN}✅ Removed .ruby-lsp directory${NC}\n"
else
  echo -e "${YELLOW}ℹ️  No .ruby-lsp directory found (already clean)${NC}\n"
fi

# Step 2: Create wrapper script
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Step 2: Creating ruby-lsp wrapper script...${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

WRAPPER_DIR="$HOME/.local/bin"
WRAPPER_PATH="$WRAPPER_DIR/ruby-lsp-wrapper"

mkdir -p "$WRAPPER_DIR"

# Backup existing wrapper if it exists
if [ -f "$WRAPPER_PATH" ]; then
  BACKUP_FILE="$WRAPPER_PATH.backup.$(date +%Y%m%d_%H%M%S)"
  cp "$WRAPPER_PATH" "$BACKUP_FILE"
  echo -e "${YELLOW}ℹ️  Backed up existing wrapper to: ${BACKUP_FILE}${NC}"
fi

# Create version-manager-specific wrapper
if [ "$VERSION_MANAGER" = "mise" ]; then
  cat > "$WRAPPER_PATH" << 'EOF'
#!/usr/bin/env bash
# Ruby LSP Wrapper for Neovim + mise
# Ensures ruby-lsp uses the correct Ruby version for each project

# Get the correct Ruby bin path from mise for the current directory
RUBY_BIN_DIR=$(mise x -- ruby -e 'puts RbConfig::CONFIG["bindir"]')

# Prepend the correct Ruby bin directory to PATH
export PATH="$RUBY_BIN_DIR:$PATH"

# Execute ruby-lsp with the correct Ruby in PATH
exec ruby-lsp "$@"
EOF

elif [ "$VERSION_MANAGER" = "asdf" ]; then
  cat > "$WRAPPER_PATH" << 'EOF'
#!/usr/bin/env bash
# Ruby LSP Wrapper for Neovim + asdf
# Ensures ruby-lsp uses the correct Ruby version for each project

# Source asdf
. "$HOME/.asdf/asdf.sh"

# Get the correct Ruby bin path from asdf for the current directory
RUBY_BIN_DIR=$(asdf exec ruby -e 'puts RbConfig::CONFIG["bindir"]')

# Prepend the correct Ruby bin directory to PATH
export PATH="$RUBY_BIN_DIR:$PATH"

# Execute ruby-lsp with the correct Ruby in PATH
exec ruby-lsp "$@"
EOF

elif [ "$VERSION_MANAGER" = "rbenv" ]; then
  cat > "$WRAPPER_PATH" << 'EOF'
#!/usr/bin/env bash
# Ruby LSP Wrapper for Neovim + rbenv
# Ensures ruby-lsp uses the correct Ruby version for each project

# Initialize rbenv
eval "$(rbenv init -)"

# Get the correct Ruby bin path from rbenv for the current directory
RUBY_BIN_DIR=$(rbenv exec ruby -e 'puts RbConfig::CONFIG["bindir"]')

# Prepend the correct Ruby bin directory to PATH
export PATH="$RUBY_BIN_DIR:$PATH"

# Execute ruby-lsp with the correct Ruby in PATH
exec ruby-lsp "$@"
EOF

else
  echo -e "${RED}❌ ERROR: No supported version manager found (mise/asdf/rbenv)${NC}"
  exit 1
fi

chmod +x "$WRAPPER_PATH"
echo -e "${GREEN}✅ Created wrapper: $WRAPPER_PATH${NC}"
echo -e "${BLUE}   Using: $VERSION_MANAGER${NC}\n"

# Step 3: Create Neovim configuration
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Step 3: Creating Neovim configuration...${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

NVIM_CONFIG_DIR="$HOME/.config/nvim/lua/plugins"
mkdir -p "$NVIM_CONFIG_DIR"

# Backup existing configuration if it exists
if [ -f "$NVIM_CONFIG_DIR/ruby-lsp.lua" ]; then
  BACKUP_FILE="$NVIM_CONFIG_DIR/ruby-lsp.lua.backup.$(date +%Y%m%d_%H%M%S)"
  cp "$NVIM_CONFIG_DIR/ruby-lsp.lua" "$BACKUP_FILE"
  echo -e "${YELLOW}ℹ️  Backed up existing config to: ${BACKUP_FILE}${NC}"
fi

# Create ruby-lsp.lua configuration
cat > "$NVIM_CONFIG_DIR/ruby-lsp.lua" << 'EOF'
-- ============================================================================
-- Ruby LSP Configuration for LazyVim + Version Managers
-- ============================================================================
-- Uses a wrapper script to ensure ruby-lsp always uses the correct Ruby
-- version for each project (works with mise, asdf, rbenv)
--
-- Generated by: fix-ruby-lsp.sh
-- ============================================================================

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ruby_lsp = {
          cmd = { vim.fn.expand("~/.local/bin/ruby-lsp-wrapper") },
        },
      },
    },
  },
}
EOF

echo -e "${GREEN}✅ Created/Updated: $NVIM_CONFIG_DIR/ruby-lsp.lua${NC}"

# Remove old ruby-lsp-env.lua if it exists (no longer needed)
if [ -f "$NVIM_CONFIG_DIR/ruby-lsp-env.lua" ]; then
  BACKUP_FILE="$NVIM_CONFIG_DIR/ruby-lsp-env.lua.backup.$(date +%Y%m%d_%H%M%S)"
  mv "$NVIM_CONFIG_DIR/ruby-lsp-env.lua" "$BACKUP_FILE"
  echo -e "${YELLOW}ℹ️  Removed old ruby-lsp-env.lua (no longer needed)${NC}"
  echo -e "${YELLOW}   Backup saved to: ${BACKUP_FILE}${NC}"
fi

echo ""

# Step 4: Create .ruby-lsp/.gitignore
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}Step 4: Creating .ruby-lsp/.gitignore...${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

mkdir -p .ruby-lsp
echo "*" > .ruby-lsp/.gitignore
echo -e "${GREEN}✅ Created .ruby-lsp/.gitignore${NC}"
echo -e "${YELLOW}ℹ️  This prevents the LSP cache from being committed to git${NC}\n"

# Summary
echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║                  ✅ Fix Applied Successfully!              ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}\n"

echo -e "${YELLOW}📋 Next steps:${NC}\n"
echo -e "  1️⃣  ${BLUE}Close Neovim completely${NC} (if it's open):"
echo -e "      ${GREEN}:qa!${NC}\n"

echo -e "  2️⃣  ${BLUE}(Optional) Clear LazyVim cache:${NC}"
echo -e "      ${GREEN}rm -rf ~/.local/state/nvim ~/.local/share/nvim/lazy-lock.json${NC}\n"

echo -e "  3️⃣  ${BLUE}Open Neovim in this project:${NC}"
echo -e "      ${GREEN}cd $(pwd)${NC}"
echo -e "      ${GREEN}nvim .${NC}\n"

echo -e "  4️⃣  ${BLUE}Verify LSP is working:${NC}"
echo -e "      ${GREEN}:LspInfo${NC}"
echo -e "      Should show: ${GREEN}ruby_lsp${NC} with status ${GREEN}attached${NC}\n"

echo -e "${YELLOW}🐛 If problems persist:${NC}\n"
echo -e "  • Check LSP logs: ${GREEN}:LspLog${NC}"
echo -e "  • Verify Ruby version: ${GREEN}ruby --version${NC}"
echo -e "  • Check version manager: ${GREEN}${VERSION_MANAGER} current${NC}"
echo -e "  • Test wrapper manually: ${GREEN}~/.local/bin/ruby-lsp-wrapper --version${NC}"
echo -e "  • Read docs: ${GREEN}~/Projects/own/dev-toolkit/neovim-troubleshooting/README.md${NC}\n"

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"
