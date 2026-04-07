#!/bin/bash
# Claude Dev Tmux Controller
# Control claude-dev via tmux sessions for long-running tasks

set -e

CLAUDE_DEV_DIR="/workspace/extra/workspace/claude-dev"
WORKTREE_BASE="/workspace/extra/workspace/.claude-dev-worktrees"
STATE_DIR="/workspace/extra/workspace/.claude-dev-tmux-state"
MAX_SESSIONS=5
SESSION_TIMEOUT=1800  # 30 minutes

# Initialize
init() {
  mkdir -p "$STATE_DIR" "$WORKTREE_BASE"

  # Check tmux is available
  if ! command -v tmux &> /dev/null; then
    echo "❌ Error: tmux not found. Installing..."
    apt-get update && apt-get install -y tmux
  fi
}

# Generate worktree name from session name
get_worktree_path() {
  local session="$1"
  echo "$WORKTREE_BASE/$session"
}

# Create git worktree for isolation
create_worktree() {
  local session="$1"
  local worktree_path=$(get_worktree_path "$session")

  cd "$CLAUDE_DEV_DIR"

  # Check if worktree already exists
  if [ -d "$worktree_path" ]; then
    echo "📁 Using existing worktree: $worktree_path"
  else
    echo "📁 Creating worktree: $worktree_path"
    git worktree add "$worktree_path" -b "tmux/$session"
  fi

  echo "$worktree_path"
}

# Remove worktree
remove_worktree() {
  local session="$1"
  local worktree_path=$(get_worktree_path "$session")

  if [ -d "$worktree_path" ]; then
    cd "$CLAUDE_DEV_DIR"
    git worktree remove "$worktree_path" --force 2>/dev/null || true
    git branch -D "tmux/$session" 2>/dev/null || true
  fi
}

# Start a new session
cmd_start() {
  local session="$1"
  local prompt="${2:-}"

  if [ -z "$session" ]; then
    echo "❌ Error: Session name required"
    echo "   Usage: claude-dev-tmux start <name> [\"prompt\"]"
    exit 1
  fi

  init

  # Check max sessions
  local active_count=$(tmux list-sessions -F "#{session_name}" 2>/dev/null | grep -c "^cdt-" || echo "0")
  if [ "$active_count" -ge "$MAX_SESSIONS" ]; then
    echo "❌ Error: Max sessions ($MAX_SESSIONS) reached"
    echo "   Kill a session: claude-dev-tmux kill <name>"
    exit 1
  fi

  # Create worktree
  local worktree_path=$(create_worktree "$session")

  # Full session name with prefix
  local tmux_session="cdt-$session"

  # Check if session already exists
  if tmux has-session -t "$tmux_session" 2>/dev/null; then
    echo "⚠️  Session already exists: $session"
    echo "   View: claude-dev-tmux view $session"
    exit 1
  fi

  # Load API config
  local nanoclaw_env="/workspace/extra/nanoclaw.env"
  if [ -f "$nanoclaw_env" ]; then
    export $(grep -E '^(ANTHROPIC_API_KEY|ANTHROPIC_BASE_URL)=' "$nanoclaw_env" | xargs)
  fi

  echo "🚀 Starting session: $session"
  echo "   Worktree: $worktree_path"

  # Create tmux session with claude-dev ready
  tmux new-session -d -s "$tmux_session" -c "$worktree_path"

  # Set environment in tmux
  tmux set-environment -t "$tmux_session" ANTHROPIC_API_KEY "$ANTHROPIC_API_KEY"
  tmux set-environment -t "$tmux_session" ANTHROPIC_BASE_URL "$ANTHROPIC_BASE_URL"

  # Start claude-dev in the session
  tmux send-keys -t "$tmux_session" "cd '$worktree_path' && unset CLAUDE_CODE_FORCE_INTERACTIVE && bun run src/main.tsx -p --bare" Enter

  # Save state
  echo "$worktree_path" > "$STATE_DIR/$session.path"
  echo "$(date +%s)" > "$STATE_DIR/$session.started"

  # Send initial prompt if provided
  if [ -n "$prompt" ]; then
    echo "   Prompt: $prompt"
    sleep 2  # Wait for claude-dev to start
    tmux send-keys -t "$tmux_session" "$prompt" Enter
  fi

  echo ""
  echo "✅ Session started!"
  echo "   View output: claude-dev-tmux view $session"
  echo "   Send prompt: claude-dev-tmux send $session \"your message\""
  echo "   Check status: claude-dev-tmux status $session"
}

# List all sessions
cmd_list() {
  init

  echo "📋 Active Claude Dev Sessions"
  echo ""

  local sessions=$(tmux list-sessions -F "#{session_name}" 2>/dev/null | grep "^cdt-" | sed 's/^cdt-//')

  if [ -z "$sessions" ]; then
    echo "   No active sessions"
    echo ""
    echo "   Start one: claude-dev-tmux start mytask \"implement X\""
    return
  fi

  printf "%-20s %-10s %-30s\n" "SESSION" "STATUS" "WORKTREE"
  printf "%-20s %-10s %-30s\n" "------" "------" "--------"

  for session in $sessions; do
    local status=$(cmd_status_internal "$session")
    local worktree=$(cat "$STATE_DIR/$session.path" 2>/dev/null || echo "N/A")
    worktree=$(basename "$worktree")
    printf "%-20s %-10s %-30s\n" "$session" "$status" "$worktree"
  done
}

# Internal status check
cmd_status_internal() {
  local session="$1"
  local tmux_session="cdt-$session"

  if tmux has-session -t "$tmux_session" 2>/dev/null; then
    echo "running"
  else
    echo "stopped"
  fi
}

# Check session status
cmd_status() {
  local session="$1"

  if [ -z "$session" ]; then
    cmd_list
    return
  fi

  init

  local tmux_session="cdt-$session"
  local status=$(cmd_status_internal "$session")

  echo "📊 Session: $session"
  echo "   Status: $status"

  if [ -f "$STATE_DIR/$session.started" ]; then
    local started=$(cat "$STATE_DIR/$session.started")
    local elapsed=$(($(date +%s) - started))
    local minutes=$((elapsed / 60))
    echo "   Runtime: ${minutes}m"
  fi

  if [ -f "$STATE_DIR/$session.path" ]; then
    echo "   Worktree: $(cat "$STATE_DIR/$session.path")"
  fi

  if [ "$status" = "running" ]; then
    echo ""
    echo "   View: claude-dev-tmux view $session"
    echo "   Send: claude-dev-tmux send $session \"message\""
  fi
}

# View session output
cmd_view() {
  local session="$1"
  local lines="${2:-50}"

  if [ -z "$session" ]; then
    echo "❌ Error: Session name required"
    exit 1
  fi

  init

  local tmux_session="cdt-$session"

  if ! tmux has-session -t "$tmux_session" 2>/dev/null; then
    echo "❌ Session not found: $session"
    exit 1
  fi

  echo "🖥️  Session: $session (last $lines lines)"
  echo ""
  tmux capture-pane -t "$tmux_session" -p -S -$lines 2>/dev/null || tmux capture-pane -t "$tmux_session" -p
}

# Send prompt to session
cmd_send() {
  local session="$1"
  local prompt="${2:-}"

  if [ -z "$session" ] || [ -z "$prompt" ]; then
    echo "❌ Error: Session name and prompt required"
    echo "   Usage: claude-dev-tmux send <name> \"prompt\""
    exit 1
  fi

  init

  local tmux_session="cdt-$session"

  if ! tmux has-session -t "$tmux_session" 2>/dev/null; then
    echo "❌ Session not running: $session"
    exit 1
  fi

  echo "📤 Sending to $session: $prompt"
  tmux send-keys -t "$tmux_session" "$prompt" Enter

  echo ""
  echo "✅ Sent! View with: claude-dev-tmux view $session"
}

# Kill session
cmd_kill() {
  local session="$1"

  if [ -z "$session" ]; then
    echo "❌ Error: Session name required"
    exit 1
  fi

  init

  local tmux_session="cdt-$session"

  if tmux has-session -t "$tmux_session" 2>/dev/null; then
    echo "🛑 Killing session: $session"
    tmux kill-session -t "$tmux_session"
  else
    echo "⚠️  Session not running: $session"
  fi

  # Cleanup state
  rm -f "$STATE_DIR/$session.path" "$STATE_DIR/$session.started"

  # Optionally remove worktree
  read -p "Remove worktree? (y/N) " -n 1 -r
  echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    remove_worktree "$session"
  fi

  echo "✅ Session killed"
}

# Interactive attach (for debugging)
cmd_attach() {
  local session="$1"

  if [ -z "$session" ]; then
    echo "❌ Error: Session name required"
    exit 1
  fi

  local tmux_session="cdt-$session"

  if ! tmux has-session -t "$tmux_session" 2>/dev/null; then
    echo "❌ Session not found: $session"
    exit 1
  fi

  echo "Attaching to $session (Ctrl+B then D to detach)..."
  tmux attach-session -t "$tmux_session"
}

# Main
command="${1:-}"
shift || true

case "$command" in
  start)
    cmd_start "$@"
    ;;
  list|ls)
    cmd_list
    ;;
  status)
    cmd_status "$@"
    ;;
  view|show)
    cmd_view "$@"
    ;;
  send)
    cmd_send "$@"
    ;;
  kill|stop)
    cmd_kill "$@"
    ;;
  attach)
    cmd_attach "$@"
    ;;
  *)
    echo "Claude Dev Tmux Controller"
    echo ""
    echo "Usage:"
    echo "  claude-dev-tmux start <name> [\"prompt\"]  # Create and start session"
    echo "  claude-dev-tmux list                       # List active sessions"
    echo "  claude-dev-tmux status [name]              # Check session status"
    echo "  claude-dev-tmux view <name> [lines]        # View output"
    echo "  claude-dev-tmux send <name> \"prompt\"      # Send prompt to session"
    echo "  claude-dev-tmux kill <name>                # Stop and cleanup"
    echo "  claude-dev-tmux attach <name>              # Interactive attach"
    echo ""
    echo "Examples:"
    echo "  claude-dev-tmux start auth \"implement JWT\""
    echo "  claude-dev-tmux send auth \"add refresh token\""
    echo "  claude-dev-tmux view auth"
    echo "  claude-dev-tmux kill auth"
    exit 1
    ;;
esac
