---
name: git-clone
description: Clone git repositories using SSH keys mounted from host. Configures SSH automatically and supports cloning from private repositories like Huawei Cloud CodeHub.
---

# Git Clone with SSH

Clone private git repositories using host-mounted SSH keys.

## Prerequisites

Host SSH directory (`~/.ssh`) must be mounted to `/workspace/extra/.ssh/` (readonly).

## Quick start

```bash
# Clone to default location (/workspace/extra/workspace/)
git-clone git@codehub.devcloud.cn-north-4.huaweicloud.com:dede125a04e64dc1927d6f57883af390/Claude.git

# Clone to specific directory
git-clone git@codehub.devcloud.cn-north-4.huaweicloud.com:dede125a04e64dc1927d6f57883af390/Claude.git ./my-project

# Clone specific branch
git-clone -b develop git@codehub.devcloud.cn-north-4.huaweicloud.com:dede125a04e64dc1927d6f57883af390/Claude.git
```

## How it works

1. Copies SSH private key from `/workspace/extra/.ssh/` to container's `~/.ssh/`
2. Sets correct permissions (600) on the key
3. Adds host to `known_hosts` automatically
4. Runs `git clone` with the provided repository URL

## Available SSH keys

The script looks for these keys in order:
- `id_rsa`
- `id_ed25519`
- `id_ecdsa`

## Troubleshooting

**Permission denied (publickey)**
- Check that your public key is added to the git server
- Verify the mounted SSH directory: `ls /workspace/extra/.ssh/`

**Host key verification failed**
- The script auto-adds hosts to known_hosts, but you can manually verify:
  ```bash
  ssh-keyscan codehub.devcloud.cn-north-4.huaweicloud.com
  ```

**No SSH keys found**
- Ensure `~/.ssh` is mounted in your container config
- Check mount-allowlist.json includes the SSH directory
