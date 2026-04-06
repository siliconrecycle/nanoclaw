#!/bin/bash
# Run claude-dev in non-interactive mode (-p)
# Usage: claude-dev [options] "<prompt>"
# Example: claude-dev "fix the bug in src/main.ts"

CLAUDE_DEV_DIR="/workspace/extra/workspace/claude-dev"
NANOCLAW_ENV="/workspace/extra/nanoclaw.env"

# Load NanoClaw API configuration if available
if [ -f "$NANOCLAW_ENV" ]; then
  export $(grep -E '^(ANTHROPIC_API_KEY|ANTHROPIC_BASE_URL)=' "$NANOCLAW_ENV" | xargs)
fi

# Check if claude-dev exists
if [ ! -d "$CLAUDE_DEV_DIR" ]; then
  echo "❌ Error: claude-dev not found at $CLAUDE_DEV_DIR"
  echo "   Please clone it first: git-clone git@codehub.devcloud.cn-north-4.huaweicloud.com:dede125a04e64dc1927d6f57883af390/Claude.git"
  exit 1
fi

# Check if API key is configured
if [ -z "$ANTHROPIC_API_KEY" ]; then
  echo "❌ Error: ANTHROPIC_API_KEY not set"
  echo "   Please configure API settings in nanoclaw .env file"
  exit 1
fi

# Check if dependencies are installed
if [ ! -d "$CLAUDE_DEV_DIR/node_modules" ]; then
  echo "📦 Installing claude-dev dependencies..."
  cd "$CLAUDE_DEV_DIR" && bun install 2>&1
fi

# Ensure we're on the correct branch
cd "$CLAUDE_DEV_DIR"
git checkout feature/new-approach 2>/dev/null || true

# Run claude-dev with -p (non-interactive) mode
# Key: unset CLAUDE_CODE_FORCE_INTERACTIVE to allow -p mode to work
unset CLAUDE_CODE_FORCE_INTERACTIVE

# Default to -p --bare mode for non-interactive usage
# Pass through all arguments
exec bun run src/main.tsx -p --bare "$@"
