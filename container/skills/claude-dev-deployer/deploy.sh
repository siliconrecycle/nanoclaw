#!/bin/bash
# Deploy claude-dev binary to system

set -e

BINARY_PATH=""
BACKUP=false
ROLLBACK=false
SYSTEM_DIR="/usr/local/bin"
DEPLOYED_NAME="claude-dev-bin"

deploy_binary() {
  local src="$1"
  local dest="$SYSTEM_DIR/$DEPLOYED_NAME"

  echo "🚀 Deploying claude-dev..."
  echo "   Source: $src"
  echo "   Target: $dest"

  # Create backup if exists
  if [ -f "$dest" ] && [ "$BACKUP" = true ]; then
    cp "$dest" "$dest.backup.$(date +%s)"
    echo "   Backup created"
  fi

  # Copy binary
  cp "$src" "$dest"
  chmod +x "$dest"

  echo "✅ Deployment complete"
  echo ""
  echo "New version active:"
  echo "  $dest --version"
}

# Parse arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --binary)
      BINARY_PATH="$2"
      shift 2
      ;;
    --backup)
      BACKUP=true
      shift
      ;;
    --rollback)
      ROLLBACK=true
      shift
      ;;
    *)
      echo "Unknown option: $1"
      exit 1
      ;;
  esac
done

# Handle rollback
if [ "$ROLLBACK" = true ]; then
  echo "🔄 Rollback to previous version..."
  LATEST_BACKUP=$(ls -t "$SYSTEM_DIR/$DEPLOYED_NAME.backup."* 2>/dev/null | head -1)
  if [ -z "$LATEST_BACKUP" ]; then
    echo "❌ No backup found"
    exit 1
  fi
  cp "$LATEST_BACKUP" "$SYSTEM_DIR/$DEPLOYED_NAME"
  echo "✅ Rollback complete: $LATEST_BACKUP"
  exit 0
fi

# Determine binary to deploy
if [ -z "$BINARY_PATH" ]; then
  BINARY_PATH="/workspace/extra/workspace/claude-dev/claude"
fi

# Verify binary exists
if [ ! -f "$BINARY_PATH" ]; then
  echo "❌ Error: Binary not found at $BINARY_PATH"
  echo "   Build first: claude-dev-build"
  exit 1
fi

# Verify binary is tested (check for marker file)
TEST_MARKER="$BINARY_PATH.tested"
if [ ! -f "$TEST_MARKER" ]; then
  echo "⚠️  Warning: Binary may not be tested"
  echo "   Recommended: claude-dev-test --binary $BINARY_PATH"
  read -p "Continue anyway? (y/N) " -n 1 -r
  echo
  if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 1
  fi
fi

# Deploy
deploy_binary "$BINARY_PATH"

# Create test marker for deployed version
touch "$SYSTEM_DIR/$DEPLOYED_NAME.deployed"

echo ""
echo "✨ claude-dev is now updated and ready to use!"
echo ""
echo "Development cycle complete:"
echo "  1. ✏️  Develop: claude-dev 'make changes to src/...'"
echo "  2. 🔨 Build: claude-dev-build"
echo "  3. 🧪 Test: claude-dev-test"
echo "  4. 🚀 Deploy: claude-dev-deploy ← you are here"
echo ""
echo "Next: Use the updated tool for more development!"
