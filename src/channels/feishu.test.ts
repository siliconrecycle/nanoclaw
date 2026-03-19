import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { FeishuChannel } from './feishu.js';

// Mock logger
vi.mock('../logger.js', () => ({
  logger: {
    info: vi.fn(),
    error: vi.fn(),
    warn: vi.fn(),
  },
}));

// Mock @larksuite/openapi
vi.mock('@larksuite/openapi', () => ({
  Client: vi.fn().mockImplementation(() => ({
    im: {
      message: {
        create: vi.fn().mockResolvedValue({ code: 0, msg: 'success' }),
      },
    },
  })),
}));

describe('FeishuChannel', () => {
  let channel: FeishuChannel;
  const mockOnMessage = vi.fn();
  const mockOnChatMetadata = vi.fn();
  const mockRegisteredGroups = vi.fn(() => ({}));

  beforeEach(() => {
    vi.clearAllMocks();
    channel = new FeishuChannel({
      onMessage: mockOnMessage,
      onChatMetadata: mockOnChatMetadata,
      registeredGroups: mockRegisteredGroups,
    });
  });

  describe('ownsJid', () => {
    it('returns true for feishu JIDs', () => {
      expect(channel.ownsJid('feishu:123')).toBe(true);
      expect(channel.ownsJid('feishu:chat_123')).toBe(true);
    });

    it('returns false for non-feishu JIDs', () => {
      expect(channel.ownsJid('discord:123')).toBe(false);
      expect(channel.ownsJid('whatsapp:123@s.whatsapp.net')).toBe(false);
      expect(channel.ownsJid('123')).toBe(false);
    });
  });

  describe('connect', () => {
    afterEach(() => {
      delete process.env.FEISHU_APP_ID;
      delete process.env.FEISHU_APP_SECRET;
      delete process.env.FEISHU_VERIFICATION_TOKEN;
    });

    it('fails when credentials are missing', async () => {
      await channel.connect();
      expect(channel.isConnected()).toBe(false);
    });

    it('succeeds when credentials are present', async () => {
      process.env.FEISHU_APP_ID = 'test-app-id';
      process.env.FEISHU_APP_SECRET = 'test-app-secret';
      process.env.FEISHU_VERIFICATION_TOKEN = 'test-token';

      await channel.connect();
      expect(channel.isConnected()).toBe(true);
    });
  });

  describe('sendMessage', () => {
    beforeEach(() => {
      process.env.FEISHU_APP_ID = 'test-app-id';
      process.env.FEISHU_APP_SECRET = 'test-app-secret';
      process.env.FEISHU_VERIFICATION_TOKEN = 'test-token';
    });

    afterEach(() => {
      delete process.env.FEISHU_APP_ID;
      delete process.env.FEISHU_APP_SECRET;
      delete process.env.FEISHU_VERIFICATION_TOKEN;
    });

    it('fails when not connected', async () => {
      // Don't call connect
      await channel.sendMessage('feishu:123', 'Hello');
      // Should log error but not throw
    });

    it('sends message to valid JID', async () => {
      await channel.connect();
      await channel.sendMessage('feishu:chat_123', 'Hello');
      // Should call Feishu API
    });

    it('handles invalid JID', async () => {
      await channel.connect();
      await channel.sendMessage('invalid', 'Hello');
      // Should log error
    });
  });

  describe('disconnect', () => {
    it('disconnects successfully', async () => {
      process.env.FEISHU_APP_ID = 'test-app-id';
      process.env.FEISHU_APP_SECRET = 'test-app-secret';
      await channel.connect();
      expect(channel.isConnected()).toBe(true);

      await channel.disconnect();
      expect(channel.isConnected()).toBe(false);
    });
  });
});
