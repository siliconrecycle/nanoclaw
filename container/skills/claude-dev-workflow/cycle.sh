#!/bin/bash
# Claude Dev Self-Improvement Workflow
# Orchestrates the develop-build-test-deploy cycle with Git safety

set -e

PHASE=""
AUTO=false
PROMPT=""
STATE_DIR="/workspace/extra/.claude-dev-cycle"
BINARY_PATH="/workspace/extra/workspace/claude-dev/claude"
FEATURE_NAME=""

# Initialize state directory
init_state() {
  mkdir -p "$STATE_DIR"
  if [ ! -f "$STATE_DIR/current-phase" ]; then
    echo "idle" > "$STATE_DIR/current-phase"
  fi
}

# Generate feature name from prompt
generate_feature_name() {
  local prompt="$1"
  # Extract key words, limit length, replace spaces with dashes
  echo "$prompt" | tr '[:upper:]' '[:lower:]' | \
    sed 's/[^a-z0-9]/-/g' | \
    sed 's/--*/-/g' | \
    sed 's/^-//;s/-$//' | \
    cut -c1-40
}

# Get current phase
get_phase() {
  cat "$STATE_DIR/current-phase" 2>/dev/null || echo "idle"
}

# Set current phase
set_phase() {
  echo "$1" > "$STATE_DIR/current-phase"
  echo "[Phase: $1]"
}

# Run development phase
develop_phase() {
  if [ -z "$PROMPT" ]; then
    echo "❌ Error: Development phase requires a prompt"
    echo "   Usage: claude-dev-cycle 'your development prompt'"
    exit 1
  fi

  set_phase "develop"
  echo "📝 Development Phase"
  echo "   Prompt: $PROMPT"
  echo ""

  # Generate feature name from prompt
  FEATURE_NAME=$(generate_feature_name "$PROMPT")

  # Start git branch for this development
  echo "🌿 Creating feature branch: $FEATURE_NAME"
  claude-dev-git start "$FEATURE_NAME" || {
    echo "⚠️  Git branch setup failed, continuing anyway..."
  }

  echo ""
  echo "   Feature: $FEATURE_NAME"
  echo ""

  # Use current claude-dev to develop
  claude-dev "$PROMPT"

  echo ""
  echo "✅ Development complete"

  # Auto-proceed to build if requested
  if [ "$AUTO" = true ]; then
    echo "   Auto-proceeding to build phase..."
    build_phase
  fi
}

# Run build phase
build_phase() {
  set_phase "build"
  echo "🔨 Build Phase"
  echo ""

  claude-dev-build --output "$BINARY_PATH"

  echo "$BINARY_PATH" > "$STATE_DIR/last-binary"
  echo ""
  echo "✅ Build complete"

  if [ "$AUTO" = true ]; then
    echo "   Auto-proceeding to test phase..."
    test_phase
  fi
}

# Run test phase
test_phase() {
  set_phase "test"
  echo "🧪 Test Phase"
  echo ""

  local binary="$BINARY_PATH"
  if [ -f "$STATE_DIR/last-binary" ]; then
    binary=$(cat "$STATE_DIR/last-binary")
  fi

  if claude-dev-test --binary "$binary"; then
    touch "$binary.tested"
    echo "passed" > "$STATE_DIR/test-results"

    # Mark as tested in git
    claude-dev-git mark-tested "${PROMPT:-Development complete}"

    echo ""
    echo "✅ All tests passed"

    if [ "$AUTO" = true ]; then
      echo "   Auto-proceeding to deploy phase..."
      deploy_phase
    fi
  else
    echo "failed" > "$STATE_DIR/test-results"
    echo ""
    echo "❌ Tests failed"
    echo "   Options:"
    echo "     1. Fix and retry: claude-dev-cycle --phase build"
    echo "     2. Abort: claude-dev-git abort"
    exit 1
  fi
}

# Run deploy phase
deploy_phase() {
  set_phase "deploy"
  echo "🚀 Deploy Phase"
  echo ""

  local binary="$BINARY_PATH"
  if [ -f "$STATE_DIR/last-binary" ]; then
    binary=$(cat "$STATE_DIR/last-binary")
  fi

  # Merge git branch first
  echo "🔀 Merging feature branch..."
  claude-dev-git merge || {
    echo "❌ Merge failed. Options:"
    echo "   1. Fix conflicts manually, then: claude-dev-git merge --force"
    echo "   2. Abort: claude-dev-git abort"
    exit 1
  }

  echo ""
  echo "📦 Deploying binary..."
  claude-dev-deploy --binary "$binary"

  # Cleanup feature branch
  echo ""
  echo "🧹 Cleaning up..."
  claude-dev-git cleanup

  echo "$binary" > "$STATE_DIR/deployed-version"
  echo "deployed" > "$STATE_DIR/current-phase"
  echo ""
  echo "✅ Deployment complete"
  echo ""
  echo "🎉 Cycle complete! The improved claude-dev is now active."
  echo "   Ready for next iteration."
}

# Show status
show_status() {
  echo "📊 Claude Dev Workflow Status"
  echo ""
  echo "Current Phase: $(get_phase)"

  if [ -f "$STATE_DIR/last-binary" ]; then
    echo "Last Binary: $(cat "$STATE_DIR/last-binary")"
  fi

  if [ -f "$STATE_DIR/test-results" ]; then
    echo "Last Test: $(cat "$STATE_DIR/test-results")"
  fi

  if [ -f "$STATE_DIR/deployed-version" ]; then
    echo "Deployed: $(cat "$STATE_DIR/deployed-version")"
  fi
}

# Main execution
main() {
  init_state

  # Parse arguments
  while [[ $# -gt 0 ]]; do
    case $1 in
      --phase)
        PHASE="$2"
        shift 2
        ;;
      --auto)
        AUTO=true
        shift
        ;;
      --status)
        show_status
        exit 0
        ;;
      --help|-h)
        echo "Claude Dev Self-Improvement Workflow"
        echo ""
        echo "Usage:"
        echo "  claude-dev-cycle 'development prompt'    # Full cycle"
        echo "  claude-dev-cycle --phase build           # Specific phase"
        echo "  claude-dev-cycle --auto 'prompt'         # Auto-proceed"
        echo "  claude-dev-cycle --status                # Show status"
        echo ""
        echo "Phases: develop → build → test → deploy"
        exit 0
        ;;
      *)
        PROMPT="$1"
        shift
        ;;
    esac
  done

  # Execute requested phase or full cycle
  case "$PHASE" in
    develop)
      develop_phase
      ;;
    build)
      build_phase
      ;;
    test)
      test_phase
      ;;
    deploy)
      deploy_phase
      ;;
    "")
      # Full cycle
      if [ -z "$PROMPT" ]; then
        echo "❌ Error: Please provide a development prompt or specify --phase"
        echo "   claude-dev-cycle 'add feature X'"
        echo "   claude-dev-cycle --phase build"
        exit 1
      fi

      echo "🔄 Starting full development cycle..."
      echo ""
      develop_phase
      build_phase
      test_phase
      deploy_phase
      ;;
    *)
      echo "❌ Unknown phase: $PHASE"
      echo "   Valid phases: develop, build, test, deploy"
      exit 1
      ;;
  esac
}

main "$@"
