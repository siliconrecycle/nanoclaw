#!/bin/bash
# Claude Dev Self-Improvement Workflow
# Orchestrates the develop-build-test-deploy cycle

set -e

PHASE=""
AUTO=false
PROMPT=""
STATE_DIR="/workspace/extra/.claude-dev-cycle"
BINARY_PATH="/workspace/extra/workspace/claude-dev/claude"

# Initialize state directory
init_state() {
  mkdir -p "$STATE_DIR"
  if [ ! -f "$STATE_DIR/current-phase" ]; then
    echo "idle" > "$STATE_DIR/current-phase"
  fi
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
    echo "   Fix issues and retry: claude-dev-cycle --phase build"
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

  claude-dev-deploy --binary "$binary"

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
