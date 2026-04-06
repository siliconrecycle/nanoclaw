---
name: claude-dev-git
description: Git branch management for claude-dev self-improvement workflow. Creates isolated feature branches, tracks development state, and merges only after verification.
---

# Claude Dev Git Manager

Git branch management for safe claude-dev development.

## Purpose

Ensure claude-dev development is isolated and verified before merging:

```
main (stable) ──► feature/auto-xxx (development)
                      │
                      ▼ (test & verify)
                      │
main ◄────────── merge (only if tests pass)
```

## Workflow

1. **Start Development**: Create feature branch from current branch
2. **Develop**: Make changes on isolated branch
3. **Test**: Build and test on feature branch
4. **Merge**: Only merge if all tests pass
5. **Cleanup**: Remove feature branch after merge

## Usage

```bash
# Start new development session
claude-dev-git start "add-json-output-flag"
# Creates: feature/add-json-output-flag

# Check current branch status
claude-dev-git status

# Merge after successful test
claude-dev-git merge
# Merges feature/xxx → original-branch

# Abort and cleanup (on failure)
claude-dev-git abort
# Removes feature branch, returns to original
```

## State Management

State stored in `/workspace/extra/.claude-dev-git/`:
- `original-branch`: Branch we started from
- `feature-branch`: Current development branch
- `development-phase`: start | developing | testing | merging | done

## Safety

- Won't merge if tests failed
- Won't allow dirty working tree when starting
- Auto-stashes changes on abort
- Keeps backup branch before merge
