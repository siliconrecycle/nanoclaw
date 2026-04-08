#!/bin/bash
# Test claude-dev binary

set -e

BINARY_PATH=""
VERBOSE=false

# Parse arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --binary)
      BINARY_PATH="$2"
      shift 2
      ;;
    --verbose)
      VERBOSE=true
      shift
      ;;
    *)
      echo "Unknown option: $1"
      exit 1
      ;;
  esac
done

# Determine binary to test
if [ -z "$BINARY_PATH" ]; then
  BINARY_PATH="/workspace/extra/workspace/claude-dev/claude"
fi

echo "🧪 Testing claude-dev binary: $BINARY_PATH"
echo ""

# Test 1: Binary exists
if [ ! -f "$BINARY_PATH" ]; then
  echo "❌ FAIL: Binary not found at $BINARY_PATH"
  exit 1
fi
echo "✓ Binary exists"

# Test 2: Binary is executable
if [ ! -x "$BINARY_PATH" ]; then
  echo "❌ FAIL: Binary is not executable"
  exit 1
fi
echo "✓ Binary is executable"

# Test 3: Version check (if supported)
echo ""
echo "📋 Checking version..."
if ! "$BINARY_PATH" --version 2>/dev/null; then
  echo "⚠️  Version check skipped (may not be supported)"
fi

# Test 4: Non-interactive mode (-p)
echo ""
echo "🎯 Testing non-interactive mode (-p)..."

# Load API config
NANOCLAW_ENV="/workspace/extra/nanoclaw.env"
if [ -f "$NANOCLAW_ENV" ]; then
  export $(grep -E '^(ANTHROPIC_API_KEY|ANTHROPIC_BASE_URL)=' "$NANOCLAW_ENV" | xargs)
fi

if [ -z "$ANTHROPIC_API_KEY" ]; then
  echo "❌ FAIL: ANTHROPIC_API_KEY not configured"
  exit 1
fi

# Run simple test prompt
cd "$(dirname "$BINARY_PATH")"
TEST_OUTPUT=$(echo "What is 2+2?" | "$BINARY_PATH" -p --bare "Calculate 2+2" 2>&1) || true

if [ -z "$TEST_OUTPUT" ]; then
  echo "❌ FAIL: No output from -p mode"
  exit 1
fi

if echo "$TEST_OUTPUT" | grep -q "error\|Error\|ERROR"; then
  echo "❌ FAIL: Error in output:"
  echo "$TEST_OUTPUT"
  exit 1
fi

echo "✓ Non-interactive mode works"
echo "   Output preview: $(echo "$TEST_OUTPUT" | head -1 | cut -c1-50)"

# Test 5: Check for TUI artifacts (should not have them in -p mode)
if echo "$TEST_OUTPUT" | grep -q "\[?2026\|\\[2D\\[3B\|Claude Code v"; then
  echo "⚠️  Warning: Possible TUI escape sequences in output"
fi

echo ""
echo "✅ All tests passed!"
echo ""
echo "Binary is ready for deployment:"
echo "  claude-dev-deploy --binary $BINARY_PATH"
