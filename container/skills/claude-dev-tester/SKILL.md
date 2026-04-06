---
name: claude-dev-tester
description: Test claude-dev binary before deployment. Runs smoke tests and validates -p (non-interactive) mode functionality.
---

# Claude Dev Tester

Test claude-dev binary to ensure it works correctly before deployment.

## When to Use

After building a new claude-dev binary, validate it works before replacing the production version.

## Test Coverage

1. **Smoke Test**: Binary exists and is executable
2. **Version Check**: Can report version
3. **Non-Interactive Mode (-p)**: Core functionality works
4. **API Connectivity**: Can connect to configured API

## Usage

```bash
# Test default binary
claude-dev-test

# Test specific binary
claude-dev-test --binary /path/to/claude-dev-new

# Test with verbose output
claude-dev-test --verbose
```

## Test Results

Returns exit code 0 on success, non-zero on failure with detailed error message.

## Example

```bash
# Build and test workflow
claude-dev-build --output /tmp/claude-test
claude-dev-test --binary /tmp/claude-test
# Only deploy if test passes
claude-dev-deploy --binary /tmp/claude-test
```
