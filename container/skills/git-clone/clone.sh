#!/bin/bash
# Git clone with SSH key setup for mounted credentials

set -e

SSH_MOUNT_DIR="/workspace/extra/.ssh"
SSH_DIR="$HOME/.ssh"

# Parse arguments
BRANCH=""
TARGET_DIR=""
REPO_URL=""

while [[ $# -gt 0 ]]; do
  case $1 in
    -b|--branch)
      BRANCH="$2"
      shift 2
      ;;
    -*)
      echo "Unknown option: $1"
      exit 1
      ;;
    *)
      if [[ -z "$REPO_URL" ]]; then
        REPO_URL="$1"
      elif [[ -z "$TARGET_DIR" ]]; then
        TARGET_DIR="$1"
      fi
      shift
      ;;
  esac
done

if [[ -z "$REPO_URL" ]]; then
  echo "Usage: git-clone [-b branch] <repository-url> [target-directory]"
  echo ""
  echo "Examples:"
  echo "  git-clone git@github.com:user/repo.git"
  echo "  git-clone git@github.com:user/repo.git ./my-project"
  echo "  git-clone -b develop git@github.com:user/repo.git"
  exit 1
fi

# Set default target if not provided
if [[ -z "$TARGET_DIR" ]]; then
  # Extract repo name from URL
  REPO_NAME=$(basename "$REPO_URL" .git)
  TARGET_DIR="/workspace/extra/workspace/$REPO_NAME"
fi

echo "🔧 Setting up SSH..."

# Check if SSH mount exists
if [[ ! -d "$SSH_MOUNT_DIR" ]]; then
  echo "❌ Error: SSH directory not mounted at $SSH_MOUNT_DIR"
  echo "   Ensure ~/.ssh is mounted in your container configuration."
  exit 1
fi

# Create SSH directory
mkdir -p "$SSH_DIR"
chmod 700 "$SSH_DIR"

# Find and copy SSH key
KEY_COPIED=false
for keyname in id_rsa id_ed25519 id_ecdsa; do
  if [[ -f "$SSH_MOUNT_DIR/$keyname" ]]; then
    echo "   Found $keyname"
    cp "$SSH_MOUNT_DIR/$keyname" "$SSH_DIR/"
    chmod 600 "$SSH_DIR/$keyname"
    KEY_COPIED=true
  fi
done

if [[ "$KEY_COPIED" == false ]]; then
  echo "❌ Error: No SSH keys found in $SSH_MOUNT_DIR"
  echo "   Expected: id_rsa, id_ed25519, or id_ecdsa"
  exit 1
fi

# Copy config if exists
if [[ -f "$SSH_MOUNT_DIR/config" ]]; then
  cp "$SSH_MOUNT_DIR/config" "$SSH_DIR/"
  chmod 600 "$SSH_DIR/config"
fi

# Extract host from URL for known_hosts
# Format: git@host:path/to/repo.git
SSH_HOST=$(echo "$REPO_URL" | sed -E 's/.*@([^:]+):.*/\1/')

if [[ -n "$SSH_HOST" && "$SSH_HOST" != "$REPO_URL" ]]; then
  echo "🔑 Adding $SSH_HOST to known_hosts..."
  ssh-keyscan -H "$SSH_HOST" >> "$SSH_DIR/known_hosts" 2>/dev/null || {
    echo "   ⚠️  Could not scan host keys (network may be restricted)"
  }
fi

# Build git clone command
CLONE_CMD="git clone"
if [[ -n "$BRANCH" ]]; then
  CLONE_CMD="$CLONE_CMD -b $BRANCH"
fi
CLONE_CMD="$CLONE_CMD $REPO_URL $TARGET_DIR"

echo ""
echo "📦 Cloning repository..."
echo "   URL: $REPO_URL"
echo "   To:  $TARGET_DIR"
if [[ -n "$BRANCH" ]]; then
  echo "   Branch: $BRANCH"
fi
echo ""

# Run git clone
GIT_SSH_COMMAND="ssh -o StrictHostKeyChecking=accept-new" $CLONE_CMD

echo ""
echo "✅ Clone complete: $TARGET_DIR"
