export type LogLevel = 'debug' | 'info' | 'warn' | 'error';

const colors = {
  debug: '[36m', // cyan
  info: '[32m',  // green
  warn: '[33m',  // yellow
  error: '[31m', // red
  reset: '[0m',
};

export class Logger {
  private level: LogLevel;

  constructor(level: LogLevel = 'info') {
    this.level = level;
  }

  private log(level: LogLevel, message: string, ...args: unknown[]) {
    if (this.shouldLog(level)) {
      const timestamp = new Date().toISOString();
      const color = colors[level];
      const reset = colors.reset;
      console.log(`${color}[${timestamp}] [${level.toUpperCase()}]${reset} ${message}`, ...args);
    }
  }

  private shouldLog(level: LogLevel): boolean {
    const levels: LogLevel[] = ['debug', 'info', 'warn', 'error'];
    return levels.indexOf(level) >= levels.indexOf(this.level);
  }

  debug(message: string, ...args: unknown[]) {
    this.log('debug', message, ...args);
  }

  info(message: string, ...args: unknown[]) {
    this.log('info', message, ...args);
  }

  warn(message: string, ...args: unknown[]) {
    this.log('warn', message, ...args);
  }

  error(message: string, ...args: unknown[]) {
    this.log('error', message, ...args);
  }
}

export const logger = new Logger();
