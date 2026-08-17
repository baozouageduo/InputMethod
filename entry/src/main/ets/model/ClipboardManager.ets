import { pasteboard } from '@kit.BasicServicesKit';
import { ClipboardItem } from './ImeTypes';

const MAX_HISTORY: number = 20;

export class ClipboardManager {
  private static instance: ClipboardManager = new ClipboardManager();
  private board: pasteboard.SystemPasteboard = pasteboard.getSystemPasteboard();
  private items: ClipboardItem[] = [];
  private listening: boolean = false;
  private captureGeneration: number = 0;
  private updateCallback: () => void = () => {
    this.captureSystemClipboard();
  };

  static getInstance(): ClipboardManager {
    return ClipboardManager.instance;
  }

  private constructor() {
  }

  start(): void {
    if (this.listening) {
      return;
    }
    this.captureGeneration += 1;
    this.listening = true;
    try {
      this.board.on('update', this.updateCallback);
    } catch (_) {
      this.listening = false;
      this.captureGeneration += 1;
      return;
    }
    this.captureSystemClipboard();
  }

  stop(): void {
    // Invalidate an in-flight getData() even when the listener was already
    // removed. This prevents data from the previous editor session being
    // appended after its in-memory history has been cleared.
    this.captureGeneration += 1;
    if (!this.listening) {
      return;
    }
    this.listening = false;
    try {
      this.board.off('update', this.updateCallback);
    } catch (_) {
      // The listener may already have been cleared with the IME process.
    }
  }

  resetSession(): void {
    this.stop();
    this.clearAll();
  }

  clearAll(): void {
    this.items = [];
  }

  async captureSystemClipboard(): Promise<void> {
    if (!this.listening) {
      return;
    }
    const generation: number = this.captureGeneration;
    try {
      if (!await this.board.hasData()) {
        return;
      }
      const data: pasteboard.PasteData = await this.board.getData();
      const text: string = data.getPrimaryText();
      if (this.listening && generation === this.captureGeneration && text.length > 0) {
        this.add(text);
      }
    } catch (_) {
      // Clipboard access can be denied for password fields. Keep the IME usable.
    }
  }

  async copyToSystem(text: string): Promise<void> {
    try {
      await this.board.setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text));
      if (this.listening) {
        this.add(text);
      }
    } catch (_) {
      // Clipboard writes can be restricted by the foreground application.
    }
  }

  getItems(): ClipboardItem[] {
    const result: ClipboardItem[] = [];
    this.items.forEach((item: ClipboardItem) => {
      const copy: ClipboardItem = {
        id: item.id,
        text: item.text,
        createdAt: item.createdAt,
        pinned: item.pinned,
        favorite: item.favorite
      };
      result.push(copy);
    });
    return result;
  }

  togglePinned(id: string): void {
    this.items.forEach((item: ClipboardItem) => {
      if (item.id === id) {
        item.pinned = !item.pinned;
      }
    });
    this.sortItems();
  }

  toggleFavorite(id: string): void {
    this.items.forEach((item: ClipboardItem) => {
      if (item.id === id) {
        item.favorite = !item.favorite;
      }
    });
  }

  remove(id: string): void {
    this.items = this.items.filter((item: ClipboardItem) => item.id !== id);
  }

  clearUnpinned(): void {
    this.items = this.items.filter((item: ClipboardItem) => item.pinned);
  }

  private add(text: string): void {
    const normalized: string = text.trim();
    if (normalized.length === 0) {
      return;
    }
    const old: ClipboardItem | undefined = this.items.find((item: ClipboardItem) => item.text === normalized);
    this.items = this.items.filter((item: ClipboardItem) => item.text !== normalized);
    const item: ClipboardItem = {
      id: `${Date.now()}-${normalized.length}`,
      text: normalized,
      createdAt: Date.now(),
      pinned: old ? old.pinned : false,
      favorite: old ? old.favorite : false
    };
    this.items.unshift(item);
    this.sortItems();
    if (this.items.length > MAX_HISTORY) {
      const pinned: ClipboardItem[] = this.items.filter((entry: ClipboardItem) => entry.pinned);
      const regular: ClipboardItem[] = this.items.filter((entry: ClipboardItem) => !entry.pinned).slice(0, Math.max(0, MAX_HISTORY - pinned.length));
      this.items = pinned.concat(regular).slice(0, MAX_HISTORY);
    }
  }

  private sortItems(): void {
    this.items.sort((left: ClipboardItem, right: ClipboardItem) => {
      if (left.pinned !== right.pinned) {
        return left.pinned ? -1 : 1;
      }
      return right.createdAt - left.createdAt;
    });
  }
}
