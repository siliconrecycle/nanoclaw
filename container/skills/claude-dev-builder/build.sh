#!/bin/bash
# Build claude-dev from source

set -e

CLAUDE_DEV_DIR="/workspace/extra/workspace/claude-dev"
OUTPUT_PATH=""
BRANCH=""

# Parse arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --branch)
      BRANCH="$2"
      shift 2
      ;;
    --output)
      OUTPUT_PATH="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1"
      exit 1
      ;;
  esac
done

# Check source exists
if [ ! -d "$CLAUDE_DEV_DIR" ]; then
  echo "❌ Error: claude-dev source not found at $CLAUDE_DEV_DIR"
  echo "   Run: git-clone git@codehub.devcloud.cn-north-4.huaweicloud.com:dede125a04e64dc1927d6f57883af390/Claude.git"
  exit 1
fi

cd "$CLAUDE_DEV_DIR"

# Switch branch if specified
if [ -n "$BRANCH" ]; then
  echo "📋 Switching to branch: $BRANCH"
  git checkout "$BRANCH"
fi

# Ensure dependencies
if [ ! -d "node_modules" ]; then
  echo "📦 Installing dependencies..."
  bun install
fi

# Determine output path
if [ -z "$OUTPUT_PATH" ]; then
  OUTPUT_PATH="$CLAUDE_DEV_DIR/claude"
fi

echo "🔨 Building claude-dev..."
echo "   Source: $CLAUDE_DEV_DIR"
echo "   Output: $OUTPUT_PATH"

# Build with bun
bun build src/main.tsx --compile --outfile "$OUTPUT_PATH"

echo "✅ Build complete: $OUTPUT_PATH"
echo ""
echo "Next steps:"
echo "  1. Test: claude-dev-test --binary $OUTPUT_PATH"
echo "  2. Deploy: claude-dev-deploy --binary $OUTPUT_PATH"
