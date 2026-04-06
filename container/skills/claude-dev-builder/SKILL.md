---
name: claude-dev-builder
description: Build claude-dev from source after code modifications. Compiles TypeScript and creates executable binary.
---

# Claude Dev Builder

Build claude-dev from modified source code.

## When to Use

After making code changes to claude-dev source, use this to compile the new version.

## Prerequisites

- claude-dev source cloned at `/workspace/extra/workspace/claude-dev`
- Dependencies installed (`bun install`)

## Usage

```bash
# Build from current source
claude-dev-build

# Build specific branch
claude-dev-build --branch feature/new-approach

# Build with custom output name
claude-dev-build --output /workspace/extra/workspace/claude-dev-new
```

## Output

Creates executable at:
- Default: `/workspace/extra/workspace/claude-dev/claude`
- Custom: Specified path

## Error Handling

- Validates TypeScript compilation
- Checks for missing dependencies
- Reports build errors with context
