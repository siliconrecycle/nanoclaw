---
name: claude-dev-deployer
description: Deploy tested claude-dev binary as the system-wide command. Updates /usr/local/bin/claude-dev to use the new version.
---

# Claude Dev Deployer

Deploy a tested claude-dev binary as the active system command.

## When to Use

After building and testing a new claude-dev version, deploy it to become the active tool.

## Safety

- Only deploys if tests pass
- Keeps backup of previous version
- Atomic deployment (symlink swap)

## Usage

```bash
# Deploy default built binary
claude-dev-deploy

# Deploy specific binary
claude-dev-deploy --binary /path/to/claude-dev-new

# Deploy with backup
claude-dev-deploy --backup
```

## Deployment Process

1. Verify binary exists and is tested
2. Copy to system location
3. Update /usr/local/bin/claude-dev wrapper
4. Verify deployment

## Rollback

If deployment fails, previous version can be restored:
```bash
claude-dev-deploy --rollback
```
