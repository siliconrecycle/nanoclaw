---
name: claude-dev-tmux
description: Control claude-dev via tmux sessions for long-running development tasks. Supports multiple parallel agents, real-time intervention, and persistent sessions.
---

# Claude Dev Tmux Controller

Control claude-dev through tmux sessions, enabling long-running development tasks and real-time intervention.

## Architecture

```
NanoClaw Agent
    │
    ├──► tmux new-session -s "dev-1" 
    │       └──► claude-dev -p --bare
    │
    ├──► tmux new-session -s "dev-2"
    │       └──► claude-dev -p --bare
    │
    └──► Monitor & Control
            ├──► tmux send-keys "prompt"
            ├──► tmux capture-pane (view output)
            └──► tmux has-session (check status)
```

## Commands

### Session Management

```bash
# Create and start a new agent session
claude-dev-tmux start <session-name> "<initial-prompt>"
# Example: claude-dev-tmux start auth "implement JWT authentication"

# List active sessions
claude-dev-tmux list

# View session output
claude-dev-tmux view <session-name>

# Check if session is still running
claude-dev-tmux status <session-name>
```

### Task Control

```bash
# Send new prompt to running session
claude-dev-tmux send <session-name> "<prompt>"
# Example: claude-dev-tmux send auth "add refresh token support"

# Stop/intervene in current task
claude-dev-tmux send <session-name> "Stop. Focus on error handling first."

# Kill session
claude-dev-tmux kill <session-name>
```

### Multi-Agent (Agent Swarm)

```bash
# Start multiple parallel agents
claude-dev-tmux start frontend "implement login UI"
claude-dev-tmux start backend "implement auth API"
claude-dev-tmux start tests "write auth tests"

# Check all status
claude-dev-tmux list

# View each when done
claude-dev-tmux view frontend
```

## State Management

Sessions are stored in `/workspace/extra/.claude-dev-tmux/`:
- `<session-name>.pid` - Process ID
- `<session-name>.log` - Output log
- `<session-name>.status` - running|stopped|error

## Integration with Git Worktree

Each tmux session runs in its own git worktree for isolation:

```bash
# Auto-creates worktree when starting session
claude-dev-tmux start feature-1 "implement X"
# Creates: /workspace/extra/workspace/claude-dev-worktrees/feature-1/
```

## Safety

- Sessions auto-kill after 30 minutes of inactivity
- Max 5 concurrent sessions (configurable)
- Output truncated at 10MB per session
- Dirty worktrees are stashed before new tasks
