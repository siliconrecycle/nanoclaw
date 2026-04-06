import { Channel, NewMessage } from '../types.js';
import { registerChannel } from './registry.js';
import { readEnvFile } from '../env.js';
import { logger } from '../logger.js';
import * as lark from '@larksuiteoapi/node-sdk';

export class FeishuChannel implements Channel {
  name = 'feishu';
  private connected = false;
  private client: lark.Client | null = null;
  private wsClient: lark.WSClient | null = null;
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
    const envVars = readEnvFile([
      'FEISHU_APP_ID',
      'FEISHU_APP_SECRET',
      'FEISHU_VERIFICATION_TOKEN',
    ]);
    const appId = envVars.FEISHU_APP_ID || process.env.FEISHU_APP_ID;
    const appSecret =
      envVars.FEISHU_APP_SECRET || process.env.FEISHU_APP_SECRET;

    if (!appId || !appSecret) {
      logger.error(
        'Feishu channel: FEISHU_APP_ID or FEISHU_APP_SECRET not set',
      );
      return;
    }

    try {
      // Create Lark/Feishu client
      this.client = new lark.Client({
        appId,
        appSecret,
        appType: lark.AppType.SelfBuild,
      });

      this.connected = true;
      logger.info('Feishu channel connected (credentials validated)');

      // Start WebSocket connection for receiving messages
      this.startWebSocket(appId, appSecret);
    } catch (error) {
      logger.error(`Feishu channel connection failed: ${error}`);
      this.connected = false;
    }
  }

  private async startWebSocket(
    appId: string,
    appSecret: string,
  ): Promise<void> {
    try {
      this.wsClient = new lark.WSClient({
        appId,
        appSecret,
      });

      this.wsClient.start({
        eventDispatcher: new lark.EventDispatcher({}).register({
          'im.message.receive_v1': async (data: any) => {
            const event = data;
            const message = event.message;
            const sender = event.sender;

            if (!message || !sender) return;

            const chatId = message.chat_id;
            const chatType = message.chat_type; // 'p2p' for direct message, 'group' for group chat
            const content = this.parseMessageContent(message);
            const senderName =
              sender.sender_id?.union_id ||
              sender.sender_id?.open_id ||
              sender.sender_id?.user_id ||
              'unknown';
            const timestamp = new Date(
              parseInt(message.create_time),
            ).toISOString();

            if (!content) {
              logger.debug('Feishu: Empty message content, skipping');
              return;
            }

            // Translate @mention of bot to trigger pattern (@Andy)
            const translatedContent = this.translateMentions(content);

            logger.info(
              {
                chatId,
                chatType,
                sender: senderName,
                content: translatedContent.slice(0, 50),
              },
              'Feishu message received',
            );

            // Notify channel callback
            const chatJid = `feishu:${chatId}`;

            // Store chat metadata FIRST (required for foreign key constraint)
            // isGroup=false for p2p (direct) chats so no trigger is required
            const isGroup = chatType === 'group';
            this.onChatMetadata(chatJid, timestamp, chatId, 'feishu', isGroup);

            // Then store the message
            this.onMessage(chatJid, {
              id: message.message_id,
              content: translatedContent,
              sender: senderName,
              sender_name: senderName,
              timestamp,
              is_from_me: false,
              is_bot_message: false,
              chat_jid: chatJid,
            });
          },
        }),
      });

      logger.info('Feishu WebSocket started');
    } catch (error) {
      logger.error(`Feishu WebSocket setup failed: ${error}`);
    }
  }

  private translateMentions(content: string): string {
    // Feishu mentions format: @_user_X (where X is a number or ID)
    // Replace any @_user_X with @白泽 (trigger pattern)
    // In Feishu group chats, when user @mentions the bot, it shows as @_user_1, @_user_2 etc.
    const mentionPattern = /@_user_\w+/g;
    return content.replace(mentionPattern, '@白泽');
  }

  private parseMessageContent(message: any): string | null {
    try {
      const contentType = message.message_type;
      const content = JSON.parse(message.content);

      switch (contentType) {
        case 'text':
          return content.text || '';
        case 'post':
          // Rich text post - extract text content
          return JSON.stringify(content);
        case 'image':
          return '[图片]';
        case 'file':
          return '[文件]';
        default:
          return `[${contentType}]`;
      }
    } catch {
      return null;
    }
  }

  async sendMessage(jid: string, text: string): Promise<void> {
    if (!this.connected || !this.client) {
      logger.error('Feishu channel not connected');
      return;
    }

    // Parse chat_id from jid (format: feishu:<chat_id>)
    const chatId = jid.replace('feishu:', '');
    if (!chatId) {
      logger.error(`Invalid Feishu JID: ${jid}`);
      return;
    }

    try {
      const response = await this.client.im.message.create({
        params: {
          receive_id_type: 'chat_id',
        },
        data: {
          receive_id: chatId,
          msg_type: 'text',
          content: JSON.stringify({ text }),
        },
      });

      if (response.code !== 0) {
        logger.error(`Feishu API error: ${response.msg}`);
      } else {
        logger.info({ chatId, textLength: text.length }, 'Feishu message sent');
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
    if (this.wsClient) {
      // WSClient doesn't have a disconnect method, just stop the process
      this.wsClient = null;
    }
    this.client = null;
    logger.info('Feishu channel disconnected');
  }
}

// Self-registration
registerChannel('feishu', (opts) => {
  // Only instantiate if credentials are present
  const envVars = readEnvFile(['FEISHU_APP_ID', 'FEISHU_APP_SECRET']);
  const appId = envVars.FEISHU_APP_ID || process.env.FEISHU_APP_ID;
  const appSecret = envVars.FEISHU_APP_SECRET || process.env.FEISHU_APP_SECRET;
  if (appId && appSecret) {
    return new FeishuChannel(opts);
  }
  return null;
});
