import axios from 'axios';
import { Channel, NewMessage } from '../types.js';
import { registerChannel } from './registry.js';
import { logger } from '../logger.js';

interface FeishuAccessToken {
  token: string;
  expire: number; // timestamp in seconds
}

export class FeishuChannel implements Channel {
  name = 'feishu';
  private connected = false;
  private accessToken: FeishuAccessToken | null = null;
  private onMessage: (chatJid: string, message: NewMessage) => void;
  private onChatMetadata: (
    chatJid: string,
    timestamp: string,
    name?: string,
    channel?: string,
    isGroup?: boolean,
  ) => void;
  private registeredGroups: () => Record<string, any>;

  constructor(opts: {
    onMessage: (chatJid: string, message: NewMessage) => void;
    onChatMetadata: (
      chatJid: string,
      timestamp: string,
      name?: string,
      channel?: string,
      isGroup?: boolean,
    ) => void;
    registeredGroups: () => Record<string, any>;
  }) {
    this.onMessage = opts.onMessage;
    this.onChatMetadata = opts.onChatMetadata;
    this.registeredGroups = opts.registeredGroups;
  }

  async connect(): Promise<void> {
    const appId = process.env.FEISHU_APP_ID;
    const appSecret = process.env.FEISHU_APP_SECRET;
    const verificationToken = process.env.FEISHU_VERIFICATION_TOKEN;

    if (!appId || !appSecret) {
      logger.error(
        'Feishu channel: FEISHU_APP_ID or FEISHU_APP_SECRET not set',
      );
      return;
    }

    try {
      // Try to get access token to validate credentials
      const token = await this.getAccessToken();
      if (token) {
        this.connected = true;
        logger.info('Feishu channel connected (credentials validated)');

        // TODO: Start webhook server or WebSocket connection
        // For now, we only support sending messages, not receiving
        logger.warn(
          'Feishu channel: Receiving messages not yet implemented. Need webhook setup.',
        );
      } else {
        logger.error('Feishu channel: Failed to obtain access token');
        this.connected = false;
      }
    } catch (error) {
      logger.error(`Feishu channel connection failed: ${error}`);
      this.connected = false;
    }
  }

  private async getAccessToken(): Promise<string | null> {
    const appId = process.env.FEISHU_APP_ID;
    const appSecret = process.env.FEISHU_APP_SECRET;

    if (!appId || !appSecret) return null;

    // Check if token is still valid (with 60s buffer)
    if (this.accessToken && this.accessToken.expire > Date.now() / 1000 + 60) {
      return this.accessToken.token;
    }

    try {
      const response = await axios.post(
        'https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal/',
        {
          app_id: appId,
          app_secret: appSecret,
        },
        {
          headers: { 'Content-Type': 'application/json; charset=utf-8' },
        },
      );

      if (response.data.code === 0) {
        this.accessToken = {
          token: response.data.tenant_access_token,
          expire: Date.now() / 1000 + response.data.expire,
        };
        return this.accessToken.token;
      } else {
        logger.error(`Feishu token API error: ${response.data.msg}`);
        return null;
      }
    } catch (error) {
      logger.error(`Feishu token request failed: ${error}`);
      return null;
    }
  }

  async sendMessage(jid: string, text: string): Promise<void> {
    if (!this.connected) {
      logger.error('Feishu channel not connected');
      return;
    }

    // Parse chat_id from jid (format: feishu:<chat_id>)
    const chatId = jid.replace('feishu:', '');
    if (!chatId) {
      logger.error(`Invalid Feishu JID: ${jid}`);
      return;
    }

    const token = await this.getAccessToken();
    if (!token) {
      logger.error('Feishu channel: No access token available');
      return;
    }

    try {
      const response = await axios.post(
        'https://open.feishu.cn/open-apis/im/v1/messages',
        {
          receive_id: chatId,
          msg_type: 'text',
          content: JSON.stringify({ text }),
        },
        {
          headers: {
            Authorization: `Bearer ${token}`,
            'Content-Type': 'application/json; charset=utf-8',
          },
          params: {
            receive_id_type: 'chat_id',
          },
        },
      );

      if (response.data.code !== 0) {
        logger.error(`Feishu API error: ${response.data.msg}`);
      }
    } catch (error) {
      logger.error(`Feishu sendMessage failed: ${error}`);
    }
  }

  isConnected(): boolean {
    return this.connected;
  }

  ownsJid(jid: string): boolean {
    return jid.startsWith('feishu:');
  }

  async disconnect(): Promise<void> {
    this.connected = false;
    this.accessToken = null;
    logger.info('Feishu channel disconnected');
  }

  // Feishu doesn't support typing indicators via API
  // async setTyping(jid: string, isTyping: boolean): Promise<void> {}

  // TODO: Implement syncGroups to fetch chat names
  // async syncGroups(force: boolean): Promise<void> {}
}

// Self-registration
registerChannel('feishu', (opts) => {
  // Only instantiate if credentials are present
  if (process.env.FEISHU_APP_ID && process.env.FEISHU_APP_SECRET) {
    return new FeishuChannel(opts);
  }
  return null;
});
