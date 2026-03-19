---
name: add-feishu
description: Add Feishu (Lark) as a channel. Can replace other channels entirely or run alongside them. Uses Feishu Open Platform bot API.
---

# Add Feishu Channel

This skill adds Feishu (Lark) support to NanoClaw, then walks through interactive setup.

## Phase 1: Pre-flight

### Check if already applied

Check if `src/channels/feishu.ts` exists. If it does, skip to Phase 3 (Setup). The code changes are already in place.

### Ask the user

**Do they already have a Feishu app configured?** If yes, collect the App ID, App Secret, and Verification Token now. If no, we'll create one in Phase 3.

## Phase 2: Apply Code Changes

### Ensure channel remote

```bash
git remote -v
```

If `feishu` is missing, add it:

```bash
git remote add feishu https://github.com/qwibitai/nanoclaw-feishu.git
```

### Merge the skill branch

```bash
git fetch feishu main
git merge feishu/main || {
  git checkout --theirs package-lock.json
  git add package-lock.json
  git merge --continue
}
```

This merges in:
- `src/channels/feishu.ts` (FeishuChannel class with self-registration via `registerChannel`)
- `src/channels/feishu.test.ts` (unit tests)
- `import './feishu.js'` appended to the channel barrel file `src/channels/index.ts`
- `@larksuite/openapi` npm dependency in `package.json`
- `FEISHU_APP_ID`, `FEISHU_APP_SECRET`, `FEISHU_VERIFICATION_TOKEN` in `.env.example`

If the merge reports conflicts, resolve them by reading the conflicted files and understanding the intent of both sides.

### Validate code changes

```bash
npm install
npm run build
npx vitest run src/channels/feishu.test.ts
```

All tests must pass (including the new Feishu tests) and build must be clean before proceeding.

## Phase 3: Setup

### Create Feishu App (if needed)

If the user doesn't have a Feishu app, share [FEISHU_SETUP.md](FEISHU_SETUP.md) which has step-by-step instructions with screenshots guidance, troubleshooting, and a token reference table.

Quick summary of what's needed:
1. Create a Feishu/Lark app at [open.feishu.cn/app](https://open.feishu.cn/app)
2. Enable "Bot" capability
3. Configure permissions: `im:message`, `im:message.group_at_msg`, `im:message.p2p_msg`
4. Generate App ID, App Secret, and Verification Token
5. Enable event subscription: add events `im.message.receive_v1`
6. Set request URL (if needed for webhook) or use WebSocket (if supported)

Wait for the user to provide the credentials.

### Configure environment

Add to `.env`:

```bash
FEISHU_APP_ID=your_app_id
FEISHU_APP_SECRET=your_app_secret
FEISHU_VERIFICATION_TOKEN=your_verification_token
```

Channels auto-enable when their credentials are present — no extra configuration needed.

Sync to container environment:

```bash
mkdir -p data/env && cp .env data/env/env
```

The container reads environment from `data/env/env`, not `.env` directly.

### Build and restart

```bash
npm run build
launchctl kickstart -k gui/$(id -u)/com.nanoclaw
```

## Phase 4: Registration

### Get Chat ID

Tell the user:

> To get the chat ID for registration:
>
> 1. In Feishu, open the chat (single chat or group) you want the bot to respond in
> 2. The chat ID can be found in the URL when opened in browser: `https://www.feishu.cn/messenger/?chatId=<chat_id>`
> 3. Alternatively, use the Feishu API to list chats
>
> The JID format for NanoClaw is: `feishu:<chat_id>`

Wait for the user to provide the chat ID.

### Register the chat

The chat ID, name, and folder name are needed. Use `npx tsx setup/index.ts --step register` with the appropriate flags.

For a main chat (responds to all messages):

```bash
npx tsx setup/index.ts --step register -- --jid "feishu:<chat-id>" --name "<chat-name>" --folder "feishu_main" --trigger "@${ASSISTANT_NAME}" --channel feishu --no-trigger-required --is-main
```

For additional chats (trigger-only):

```bash
npx tsx setup/index.ts --step register -- --jid "feishu:<chat-id>" --name "<chat-name>" --folder "feishu_<chat-name>" --trigger "@${ASSISTANT_NAME}" --channel feishu
```

## Phase 5: Verify

### Test the connection

Tell the user:

> Send a message in your registered Feishu chat:
> - For main chat: Any message works
> - For non-main: Use the trigger word (e.g., "@Andy hello")
>
> The bot should respond within a few seconds.

### Check logs if needed

```bash
tail -f logs/nanoclaw.log
```

## Troubleshooting

### Bot not responding

1. Check `FEISHU_APP_ID`, `FEISHU_APP_SECRET`, `FEISHU_VERIFICATION_TOKEN` are set in `.env` AND synced to `data/env/env`
2. Check chat is registered: `sqlite3 store/messages.db "SELECT * FROM registered_groups WHERE jid LIKE 'feishu:%'"`
3. For non-main chats: message must include trigger pattern
4. Service is running: `launchctl list | grep nanoclaw`

### Bot connected but not receiving messages

1. Verify event subscription is enabled for `im.message.receive_v1`
2. Verify request URL (if using webhook) is accessible from internet (may require ngrok for local testing)
3. Verify bot has required permissions

### Getting chat ID

If the chat ID is hard to find:
- Use Feishu API: `curl -X GET "https://open.feishu.cn/open-apis/im/v1/chats" -H "Authorization: Bearer <access_token>"`
- Access token can be obtained via App ID and App Secret

## After Setup

The Feishu channel supports:
- **Single chats** — Direct messages with the bot
- **Group chats** — Bot must be added to the group
- **Multi-channel** — Can run alongside WhatsApp or other channels (auto-enabled by credentials)

## Known Limitations

- **Webhook requirement** — Feishu requires a public URL for event subscription. Use ngrok or similar tunneling for local development.
- **Message format** — Only text messages are supported initially; rich media and cards require additional implementation.
- **Rate limiting** — Feishu API has rate limits; consider implementing retry logic.
