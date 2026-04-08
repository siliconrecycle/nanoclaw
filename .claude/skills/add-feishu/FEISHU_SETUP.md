# Feishu (Lark) Setup Guide

This guide walks through creating and configuring a Feishu (Lark) app for NanoClaw integration.

## 1. Create Feishu App

1. Go to [Feishu Open Platform](https://open.feishu.cn/app) and log in with your Feishu account.
2. Click **Create Enterprise Application**.
3. Fill in:
   - **Application Name**: e.g., "Andy Assistant"
   - **Application Description**: Optional description
   - **Category**: Choose "Office Collaboration" or other relevant category
4. Click **Confirm Creation**.

## 2. Enable Bot Capability

1. In your app dashboard, go to **Features** > **Bot**.
2. Click **Enable Bot**.
3. Configure bot settings:
   - **Bot Name**: Display name for your bot
   - **Bot Description**: Optional description
   - **Bot Avatar**: Upload an icon (optional)
4. Save changes.

## 3. Configure Permissions

1. Go to **Permissions & Scopes**.
2. Add the following permissions:
   - `im:message` (Send and receive messages)
   - `im:message.group_at_msg` (Receive @mentions in group chats)
   - `im:message.p2p_msg` (Receive personal messages)
3. Click **Create Version** (bottom of page).
4. Submit for review (usually auto-approved for development).

## 4. Get Credentials

1. Go to **Credentials & Basic Information**.
2. Copy:
   - **App ID** (`FEISHU_APP_ID`)
   - **App Secret** (`FEISHU_APP_SECRET`)
   - **Verification Token** (`FEISHU_VERIFICATION_TOKEN`) - found under **Event Subscriptions**
3. Save these values securely.

## 5. Configure Event Subscription (Webhook)

Feishu requires a public URL to send message events. For local development, use ngrok.

### Option A: Using ngrok (Recommended for local testing)

1. Install ngrok: `brew install ngrok` (macOS) or download from [ngrok.com](https://ngrok.com).
2. Start ngrok: `ngrok http 3000`
3. Copy the HTTPS URL (e.g., `https://abc123.ngrok.io`).

### Option B: Using a public server

If you have a public server with a domain, use its URL.

### Configure in Feishu:

1. Go to **Event Subscriptions**.
2. Enable event subscription.
3. Set **Request URL**: `https://your-ngrok-url.com/feishu/webhook`
4. Set **Verification Token**: Use the token from step 4.
5. Add event: `im.message.receive_v1`
6. Click **Save**.

## 6. Install App to Workspace

1. Go to **Publish & Version Management**.
2. Ensure you have a version with the correct permissions.
3. Click **Create Version** if needed.
4. Submit for review (auto-approval for development).
5. After approval, go to **Version Management** > **Available for Testing**.
6. Click **Add Testing Range** and add your workspace.
7. Go to **App Installation** and install the app to your workspace.

## 7. Configure NanoClaw

Add to your `.env` file:

```bash
FEISHU_APP_ID=your_app_id
FEISHU_APP_SECRET=your_app_secret
FEISHU_VERIFICATION_TOKEN=your_verification_token
```

Sync to container environment:

```bash
mkdir -p data/env && cp .env data/env/env
```

## 8. Start Webhook Server (Not Yet Implemented)

**Note:** The current Feishu channel implementation only supports sending messages, not receiving. To receive messages, you need to:

1. Implement a webhook server in NanoClaw (requires HTTP server integration)
2. Or use Feishu's WebSocket API (if available)

For now, you can send messages via the bot, but won't receive incoming messages automatically.

## Troubleshooting

### "Invalid verification token"

- Ensure `FEISHU_VERIFICATION_TOKEN` in `.env` matches the token in Feishu console.
- Token is case-sensitive.

### "No permission to access"

- Check app permissions include `im:message`.
- Ensure app is installed to your workspace.
- Check version is submitted and approved.

### "tenant_access_token invalid"

- App ID or App Secret incorrect.
- Token may have expired; implementation includes automatic refresh.

### Webhook URL not accessible

- Ensure ngrok is running and URL is correct.
- Check firewall/network allows incoming connections.

### Bot not responding in group chats

- Add bot to the group: open group > Settings > Group Bots > Add Bot.
- Ensure `im:message.group_at_msg` permission is granted.

## API Reference

- **Base URL**: `https://open.feishu.cn/open-apis`
- **Authentication**: Tenant Access Token (app-level)
- **Message Send**: `POST /im/v1/messages`
- **Token Refresh**: `POST /auth/v3/tenant_access_token/internal/`

## Limitations

1. **Webhook required** for receiving messages.
2. **No typing indicators** via Feishu API.
3. **Rate limits**: 100 requests per 10 seconds per app.
4. **Message size**: Text messages only, max 65,535 characters.

## Next Steps

- Implement webhook server in NanoClaw to receive messages.
- Add support for rich media (images, files, cards).
- Implement chat metadata sync for group names.