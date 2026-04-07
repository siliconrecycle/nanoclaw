#!/bin/bash
# Ralph Loop V2 - Monitor and manage claude-dev-tmux sessions
# Runs periodically to check session health and report status

set -e

STATE_DIR="/workspace/extra/.claude-dev-tmux"
LOG_FILE="$STATE_DIR/monitor.log"

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Check all sessions
check_sessions() {
  local sessions=$(tmux list-sessions -F "#{session_name}" 2>/dev/null | grep "^cdt-" | sed 's/^cdt-//')

  for session in $sessions; do
    local tmux_session="cdt-$session"
    local worktree=$(cat "$STATE_DIR/$session.path" 2>/dev/null || echo "unknown")
    local started=$(cat "$STATE_DIR/$session.started" 2>/dev/null || echo "0")
    local elapsed=$(($(date +%s) - started))

    # Check if still running
    if tmux has-session -t "$tmux_session" 2>/dev/null; then
      # Get last line of output to detect completion
      local last_line=$(tmux capture-pane -t "$tmux_session" -p -S -1 | tail -1)

      # Check for common completion signals
      if echo "$last_line" | grep -qE "(✅|✓|Complete|Done|Error|Failed)"; then
        log "$session: Task appears complete (detected completion signal)"
        echo "complete" > "$STATE_DIR/$session.status"
      else
        log "$session: Running (${elapsed}s) - $last_line"
        echo "running" > "$STATE_DIR/$session.status"
      fi
    else
      log "$session: Stopped"
      echo "stopped" > "$STATE_DIR/$session.status"
    fi
  done
}

# Main loop (if run as daemon)
if [ "${1:-}" = "--daemon" ]; then
  log "Ralph Loop V2 started"
  while true; do
    check_sessions
    sleep 60  # Check every minute
  done
else
  # One-time check
  check_sessions
fi
