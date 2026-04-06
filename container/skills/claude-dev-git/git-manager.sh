#!/bin/bash
# Claude Dev Git Manager
# Manages feature branches for safe claude-dev development

set -e

CLAUDE_DEV_DIR="/workspace/extra/workspace/claude-dev"
STATE_DIR="/workspace/extra/.claude-dev-git"

# Initialize state
init_state() {
  mkdir -p "$STATE_DIR"
}

# Get current branch
get_current_branch() {
  cd "$CLAUDE_DEV_DIR" && git rev-parse --abbrev-ref HEAD
}

# Check working tree is clean
ensure_clean_working_tree() {
  cd "$CLAUDE_DEV_DIR"
  if [ -n "$(git status --porcelain)" ]; then
    echo "❌ Error: Working tree is not clean"
    echo "   Please commit or stash changes first:"
    git status --short
    exit 1
  fi
}

# Start development: create feature branch
cmd_start() {
  local feature_name="$1"

  if [ -z "$feature_name" ]; then
    echo "❌ Error: Please provide a feature name"
    echo "   Usage: claude-dev-git start 'add-json-flag'"
    exit 1
  fi

  init_state
  cd "$CLAUDE_DEV_DIR"

  # Ensure clean state
  ensure_clean_working_tree

  # Record original branch
  local original_branch=$(get_current_branch)
  echo "$original_branch" > "$STATE_DIR/original-branch"

  # Create feature branch
  local feature_branch="feature/$feature_name"

  if git branch --list "$feature_branch" | grep -q "$feature_branch"; then
    echo "⚠️  Feature branch already exists: $feature_branch"
    echo "   Checking out existing branch..."
    git checkout "$feature_branch"
  else
    echo "🌿 Creating feature branch: $feature_branch"
    git checkout -b "$feature_branch"
  fi

  echo "$feature_branch" > "$STATE_DIR/feature-branch"
  echo "developing" > "$STATE_DIR/phase"

  echo ""
  echo "✅ Development branch ready!"
  echo "   Original: $original_branch"
  echo "   Current:  $feature_branch"
  echo ""
  echo "Next: Make changes and build"
  echo "   claude-dev 'implement feature'"
  echo "   claude-dev-build"
}

# Show status
cmd_status() {
  init_state
  cd "$CLAUDE_DEV_DIR"

  echo "📊 Git Status"
  echo ""
  echo "Repository: $CLAUDE_DEV_DIR"
  echo "Current Branch: $(get_current_branch)"
  echo ""

  if [ -f "$STATE_DIR/original-branch" ]; then
    echo "Development State:"
    echo "  Original: $(cat "$STATE_DIR/original-branch")"
    echo "  Feature:  $(cat "$STATE_DIR/feature-branch" 2>/dev/null || echo 'N/A')"
    echo "  Phase:    $(cat "$STATE_DIR/phase" 2>/dev/null || echo 'idle')"
  else
    echo "No active development session"
  fi

  echo ""
  echo "Working Tree:"
  git status --short | head -10
}

# Merge feature branch back
cmd_merge() {
  init_state
  cd "$CLAUDE_DEV_DIR"

  # Verify state
  if [ ! -f "$STATE_DIR/original-branch" ]; then
    echo "❌ Error: No development session in progress"
    echo "   Start with: claude-dev-git start 'feature-name'"
    exit 1
  fi

  local original_branch=$(cat "$STATE_DIR/original-branch")
  local feature_branch=$(cat "$STATE_DIR/feature-branch")
  local current_branch=$(get_current_branch)

  # Verify we're on feature branch
  if [ "$current_branch" != "$feature_branch" ]; then
    echo "❌ Error: Not on feature branch"
    echo "   Expected: $feature_branch"
    echo "   Current:  $current_branch"
    exit 1
  fi

  # Ensure clean working tree
  ensure_clean_working_tree

  # Check if tests passed (marker file)
  local binary_path="/workspace/extra/workspace/claude-dev/claude"
  if [ ! -f "$binary_path.tested" ]; then
    echo "❌ Error: Binary not tested"
    echo "   Run tests first: claude-dev-test"
    echo "   Or force merge: claude-dev-git merge --force"
    exit 1
  fi

  echo "🔀 Merging $feature_branch → $original_branch"

  # Create backup branch
  local backup_branch="backup/$feature_branch-$(date +%s)"
  git branch "$backup_branch"
  echo "   Backup created: $backup_branch"

  # Checkout original and merge
  git checkout "$original_branch"
  git merge --no-ff "$feature_branch" -m "Merge $feature_branch: claude-dev improvements

$(cat $STATE_DIR/commit-message 2>/dev/null || echo 'Development complete')"

  echo "merged" > "$STATE_DIR/phase"

  echo ""
  echo "✅ Merge complete!"
  echo "   Branch: $original_branch"
  echo "   Commit: $(git rev-parse --short HEAD)"
  echo ""
  echo "Next: Deploy or cleanup"
  echo "   claude-dev-deploy"
  echo "   claude-dev-git cleanup"
}

# Force merge (skip test check)
cmd_merge_force() {
  rm -f "/workspace/extra/workspace/claude-dev/claude.tested"
  touch "/workspace/extra/workspace/claude-dev/claude.tested"
  cmd_merge
}

# Cleanup: remove feature branch
cmd_cleanup() {
  init_state
  cd "$CLAUDE_DEV_DIR"

  if [ ! -f "$STATE_DIR/feature-branch" ]; then
    echo "❌ No feature branch to cleanup"
    exit 1
  fi

  local feature_branch=$(cat "$STATE_DIR/feature-branch")
  local current_branch=$(get_current_branch)
  local original_branch=$(cat "$STATE_DIR/original-branch")

  # Ensure we're on original branch
  if [ "$current_branch" != "$original_branch" ]; then
    git checkout "$original_branch"
  fi

  echo "🧹 Cleaning up $feature_branch"
  git branch -d "$feature_branch" || {
    echo "⚠️  Branch has unmerged commits, forcing deletion..."
    git branch -D "$feature_branch"
  }

  # Clear state
  rm -f "$STATE_DIR/original-branch" "$STATE_DIR/feature-branch" "$STATE_DIR/phase" "$STATE_DIR/commit-message"

  echo "✅ Cleanup complete"
  echo "   Current branch: $(get_current_branch)"
}

# Abort: discard changes and return to original
cmd_abort() {
  init_state
  cd "$CLAUDE_DEV_DIR"

  if [ ! -f "$STATE_DIR/original-branch" ]; then
    echo "❌ No development session to abort"
    exit 1
  fi

  local original_branch=$(cat "$STATE_DIR/original-branch")
  local feature_branch=$(cat "$STATE_DIR/feature-branch")

  echo "⛔ Aborting development"
  echo "   Discarding: $feature_branch"
  echo "   Returning to: $original_branch"

  # Stash any changes
  git stash push -m "Aborted: $feature_branch"

  # Checkout original and delete feature
  git checkout "$original_branch"
  git branch -D "$feature_branch" 2>/dev/null || true

  # Clear state
  rm -f "$STATE_DIR/original-branch" "$STATE_DIR/feature-branch" "$STATE_DIR/phase" "$STATE_DIR/commit-message"

  echo "✅ Abort complete"
  echo "   Current branch: $(get_current_branch)"
}

# Mark as tested (called by test phase)
cmd_mark_tested() {
  local message="${1:-'Development complete'}"
  echo "$message" > "$STATE_DIR/commit-message"
  echo "tested" > "$STATE_DIR/phase"
}

# Main
case "${1:-}" in
  start)
    cmd_start "$2"
    ;;
  status)
    cmd_status
    ;;
  merge)
    if [ "$2" = "--force" ]; then
      cmd_merge_force
    else
      cmd_merge
    fi
    ;;
  cleanup)
    cmd_cleanup
    ;;
  abort)
    cmd_abort
    ;;
  mark-tested)
    cmd_mark_tested "$2"
    ;;
  *)
    echo "Claude Dev Git Manager"
    echo ""
    echo "Usage:"
    echo "  claude-dev-git start 'feature-name'  # Create feature branch"
    echo "  claude-dev-git status                # Show current state"
    echo "  claude-dev-git merge                 # Merge after tests pass"
    echo "  claude-dev-git merge --force         # Force merge (skip test check)"
    echo "  claude-dev-git cleanup               # Remove feature branch"
    echo "  claude-dev-git abort                 # Discard and return"
    echo ""
    echo "Workflow:"
    echo "  start → develop → build → test → merge → cleanup"
    exit 1
    ;;
esac
