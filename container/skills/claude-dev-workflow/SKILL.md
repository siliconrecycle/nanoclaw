---
name: claude-dev-workflow
description: Orchestrate the complete claude-dev self-improvement cycle. Coordinates develop-build-test-deploy loop automatically.
---

# Claude Dev Self-Improvement Workflow

Orchestrate the complete development cycle where NanoClaw uses claude-dev to improve itself.

## The Cycle

```
┌─────────────────────────────────────────────────────┐
│  1. DEVELOP                                         │
│     NanoClaw uses claude-dev to modify source       │
│     ↓                                               │
│  2. BUILD                                           │
│     Compile modified source → new binary            │
│     ↓                                               │
│  3. TEST                                            │
│     Validate new binary works correctly             │
│     ↓                                               │
│  4. DEPLOY                                          │
│     Replace system claude-dev with new version      │
│     ↓                                               │
│  5. REPEAT                                          │
│     Use improved tool for next iteration            │
└─────────────────────────────────────────────────────┘
```

## Usage

```bash
# Run complete cycle
claude-dev-cycle "add feature X to claude-dev"

# Run specific phase
claude-dev-cycle --phase build
claude-dev-cycle --phase test
claude-dev-cycle --phase deploy

# Run with auto-approval (skip confirmations)
claude-dev-cycle --auto "fix bug in auth"
```

## Workflow States

The workflow maintains state in `/workspace/extra/.claude-dev-cycle/`:
- `current-phase`: What phase we're in
- `last-binary`: Path to last built binary
- `test-results`: Last test run results
- `deployed-version`: Currently active version

## Safety

- Tests must pass before deployment
- Automatic rollback on test failure
- Each phase can be run independently
- Full audit trail of changes

## Example Session

```bash
# Initial development
claude-dev-cycle "implement --json flag for output formatting"

# If tests fail, fix and rebuild
claude-dev "fix the --json flag implementation"
claude-dev-cycle --phase build
claude-dev-cycle --phase test
claude-dev-cycle --phase deploy

# Continue with improved tool
claude-dev-cycle "add --yaml flag too"
```
