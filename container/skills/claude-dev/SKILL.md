---
name: claude-dev
description: Run claude-dev (Claude Code CLI) in non-interactive mode for automated coding tasks. Supports code editing, refactoring, and development workflows using the full Claude Code capabilities.
---

# Claude Dev - Non-interactive Coding

Run Claude Code CLI (`claude-dev`) in non-interactive (`-p`) mode for automated coding tasks inside NanoClaw containers.

## Prerequisites

1. **Clone claude-dev source**
   ```bash
   git-clone git@codehub.devcloud.cn-north-4.huaweicloud.com:dede125a04e64dc1927d6f57883af390/Claude.git
   cd claude-dev
   git checkout feature/new-approach
   ```

2. **Configure API credentials** (via environment variables)
   ```bash
   export ANTHROPIC_API_KEY="your-key"
   export ANTHROPIC_BASE_URL="https://api.deepseek.com/anthropic"  # optional
   export ANTHROPIC_MODEL="deepseek-chat"  # optional
   ```

## Quick Start

```bash
# Basic usage - run a coding task
claude-dev "refactor the auth module to use async/await"

# With specific files
claude-dev "fix the bug in src/main.ts"

# Multiple prompts in sequence
cd /workspace/extra/workspace/my-project
claude-dev "add error handling to the API client"
claude-dev "write tests for the new error handling"
```

## How It Works

- Runs with `-p --bare` flags for pure non-interactive mode
- Automatically unsets `CLAUDE_CODE_FORCE_INTERACTIVE` to ensure `-p` works
- Mounts workspace at `/workspace/extra/workspace/`
- Each invocation is independent (no session persistence by default)

## Output Format

Text output (default):
```
2 + 2 equals 4.
```

## Limitations

- No interactive TUI (by design for automation)
- Each command starts fresh (use `--continue` for session persistence)
- File edits are made via the agent's tools

## Example Workflow

```bash
# 1. Clone your project
git-clone git@github.com:user/my-project.git
cd my-project

# 2. Run claude-dev for coding tasks
claude-dev "add input validation to the login form"
claude-dev "fix the CSS styling on mobile devices"

# 3. Review changes
git diff
```

## Troubleshooting

**"claude-dev not found"**
- Ensure you've cloned the repository to `/workspace/extra/workspace/claude-dev`

**"Dependencies not installed"**
- The script auto-runs `bun install` on first use

**Still showing TUI**
- Check that `CLAUDE_CODE_FORCE_INTERACTIVE` is not set in your environment
