import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { ChineseVariant, DEFAULT_SETTINGS, ImeSettings, InputMode, UserLexiconEntry } from './ImeTypes';

const STORE_NAME: string = 'open_harmony_ime_settings';

export class SettingsStore {
  private static instance: SettingsStore = new SettingsStore();
  private store: preferences.Preferences | undefined = undefined;
  private settings: ImeSettings = {
    inputMode: DEFAULT_SETTINGS.inputMode,
    chineseVariant: DEFAULT_SETTINGS.chineseVariant,
    fuzzyPinyin: DEFAULT_SETTINGS.fuzzyPinyin,
    themeId: DEFAULT_SETTINGS.themeId,
    keyboardHeightRatio: DEFAULT_SETTINGS.keyboardHeightRatio,
    candidateFontSize: DEFAULT_SETTINGS.candidateFontSize,
    soundEnabled: DEFAULT_SETTINGS.soundEnabled,
    vibrationEnabled: DEFAULT_SETTINGS.vibrationEnabled,
    vibrationStrength: DEFAULT_SETTINGS.vibrationStrength
  };
  private userLexicon: UserLexiconEntry[] = [];

  static getInstance(): SettingsStore {
    return SettingsStore.instance;
  }

  private constructor() {
    this.publish();
  }

  async initialize(context: common.Context): Promise<void> {
    try {
      this.store = await preferences.getPreferences(context, { name: STORE_NAME });
    } catch (_) {
      this.store = undefined;
      this.publish();
      return;
    }
    this.settings.inputMode = await this.readString('inputMode', DEFAULT_SETTINGS.inputMode) as InputMode;
    this.settings.chineseVariant = await this.readString('chineseVariant', DEFAULT_SETTINGS.chineseVariant) as ChineseVariant;
    this.settings.fuzzyPinyin = await this.readBoolean('fuzzyPinyin', DEFAULT_SETTINGS.fuzzyPinyin);
    this.settings.themeId = await this.readString('themeId', DEFAULT_SETTINGS.themeId);
    this.settings.keyboardHeightRatio = this.clamp(await this.readNumber('keyboardHeightRatio', DEFAULT_SETTINGS.keyboardHeightRatio), 0.30, 0.50);
    this.settings.candidateFontSize = this.clamp(await this.readNumber('candidateFontSize', DEFAULT_SETTINGS.candidateFontSize), 16, 28);
    this.settings.soundEnabled = await this.readBoolean('soundEnabled', DEFAULT_SETTINGS.soundEnabled);
    this.settings.vibrationEnabled = await this.readBoolean('vibrationEnabled', DEFAULT_SETTINGS.vibrationEnabled);
    this.settings.vibrationStrength = this.clamp(await this.readNumber('vibrationStrength', DEFAULT_SETTINGS.vibrationStrength), 10, 100);
    this.userLexicon = this.decodeUserLexicon(await this.readStringArray('userLexicon'));
    this.publish();
  }

  getSettings(): ImeSettings {
    const copy: ImeSettings = {
      inputMode: this.settings.inputMode,
      chineseVariant: this.settings.chineseVariant,
      fuzzyPinyin: this.settings.fuzzyPinyin,
      themeId: this.settings.themeId,
      keyboardHeightRatio: this.settings.keyboardHeightRatio,
      candidateFontSize: this.settings.candidateFontSize,
      soundEnabled: this.settings.soundEnabled,
      vibrationEnabled: this.settings.vibrationEnabled,
      vibrationStrength: this.settings.vibrationStrength
    };
    return copy;
  }

  async setInputMode(value: InputMode): Promise<void> {
    this.settings.inputMode = value;
    await this.save('inputMode', value);
  }

  async setChineseVariant(value: ChineseVariant): Promise<void> {
    this.settings.chineseVariant = value;
    await this.save('chineseVariant', value);
  }

  async setFuzzyPinyin(value: boolean): Promise<void> {
    this.settings.fuzzyPinyin = value;
    await this.save('fuzzyPinyin', value);
  }

  async setThemeId(value: string): Promise<void> {
    this.settings.themeId = value;
    await this.save('themeId', value);
  }

  async setKeyboardHeightRatio(value: number): Promise<void> {
    this.settings.keyboardHeightRatio = this.clamp(value, 0.30, 0.50);
    await this.save('keyboardHeightRatio', this.settings.keyboardHeightRatio);
  }

  async setCandidateFontSize(value: number): Promise<void> {
    this.settings.candidateFontSize = this.clamp(value, 16, 28);
    await this.save('candidateFontSize', this.settings.candidateFontSize);
  }

  async setSoundEnabled(value: boolean): Promise<void> {
    this.settings.soundEnabled = value;
    await this.save('soundEnabled', value);
  }

  async setVibrationEnabled(value: boolean): Promise<void> {
    this.settings.vibrationEnabled = value;
    await this.save('vibrationEnabled', value);
  }

  async setVibrationStrength(value: number): Promise<void> {
    this.settings.vibrationStrength = this.clamp(value, 10, 100);
    await this.save('vibrationStrength', this.settings.vibrationStrength);
  }

  getUserLexicon(): UserLexiconEntry[] {
    const result: UserLexiconEntry[] = [];
    this.userLexicon.forEach((entry: UserLexiconEntry) => {
      const copy: UserLexiconEntry = {
        code: entry.code,
        word: entry.word,
        frequency: entry.frequency
      };
      result.push(copy);
    });
    return result;
  }

  getUserCandidates(code: string, limit: number = 8): string[] {
    const normalized: string = this.normalizeLexiconCode(code);
    if (normalized.length === 0) {
      return [];
    }
    const matches: UserLexiconEntry[] = this.userLexicon
      .filter((entry: UserLexiconEntry) => entry.code === normalized)
      .sort((left: UserLexiconEntry, right: UserLexiconEntry) => right.frequency - left.frequency);
    return matches.slice(0, Math.max(0, limit)).map((entry: UserLexiconEntry) => entry.word);
  }

  async addUserWord(code: string, word: string): Promise<boolean> {
    const normalizedCode: string = this.normalizeLexiconCode(code);
    const normalizedWord: string = word.trim();
    if (normalizedCode.length === 0 || normalizedWord.length === 0 || normalizedWord.length > 32) {
      return false;
    }
    let existing: UserLexiconEntry | undefined = undefined;
    for (let index: number = 0; index < this.userLexicon.length; index++) {
      const entry: UserLexiconEntry = this.userLexicon[index];
      if (entry.code === normalizedCode && entry.word === normalizedWord) {
        existing = entry;
        break;
      }
    }
    if (existing !== undefined) {
      existing.frequency += 1;
    } else {
      const entry: UserLexiconEntry = { code: normalizedCode, word: normalizedWord, frequency: 1 };
      this.userLexicon.unshift(entry);
      if (this.userLexicon.length > 500) {
        this.userLexicon = this.userLexicon.slice(0, 500);
      }
    }
    await this.saveUserLexicon();
    return true;
  }

  async removeUserWord(code: string, word: string): Promise<void> {
    const normalizedCode: string = this.normalizeLexiconCode(code);
    this.userLexicon = this.userLexicon.filter((entry: UserLexiconEntry) =>
      entry.code !== normalizedCode || entry.word !== word);
    await this.saveUserLexicon();
  }

  private publish(): void {
    AppStorage.setOrCreate<InputMode>('inputMode', this.settings.inputMode);
    AppStorage.setOrCreate<ChineseVariant>('chineseVariant', this.settings.chineseVariant);
    AppStorage.setOrCreate<boolean>('fuzzyPinyin', this.settings.fuzzyPinyin);
    AppStorage.setOrCreate<string>('themeId', this.settings.themeId);
    AppStorage.setOrCreate<number>('keyboardHeightRatio', this.settings.keyboardHeightRatio);
    AppStorage.setOrCreate<number>('candidateFontSize', this.settings.candidateFontSize);
    AppStorage.setOrCreate<boolean>('soundEnabled', this.settings.soundEnabled);
    AppStorage.setOrCreate<boolean>('vibrationEnabled', this.settings.vibrationEnabled);
    AppStorage.setOrCreate<number>('vibrationStrength', this.settings.vibrationStrength);
  }

  private async readString(key: string, fallback: string): Promise<string> {
    if (!this.store) {
      return fallback;
    }
    try {
      return await this.store.get(key, fallback) as string;
    } catch (_) {
      return fallback;
    }
  }

  private async readBoolean(key: string, fallback: boolean): Promise<boolean> {
    if (!this.store) {
      return fallback;
    }
    try {
      return await this.store.get(key, fallback) as boolean;
    } catch (_) {
      return fallback;
    }
  }

  private async readNumber(key: string, fallback: number): Promise<number> {
    if (!this.store) {
      return fallback;
    }
    try {
      return await this.store.get(key, fallback) as number;
    } catch (_) {
      return fallback;
    }
  }

  private async readStringArray(key: string): Promise<string[]> {
    if (!this.store) {
      return [];
    }
    try {
      const fallback: string[] = [];
      return await this.store.get(key, fallback) as string[];
    } catch (_) {
      return [];
    }
  }

  private decodeUserLexicon(values: string[]): UserLexiconEntry[] {
    const result: UserLexiconEntry[] = [];
    values.forEach((value: string) => {
      const fields: string[] = value.split('\t');
      if (fields.length !== 3) {
        return;
      }
      const code: string = this.normalizeLexiconCode(fields[0]);
      const word: string = fields[1].trim();
      const frequency: number = Number.parseInt(fields[2]);
      if (code.length > 0 && word.length > 0 && Number.isFinite(frequency)) {
        const entry: UserLexiconEntry = { code: code, word: word, frequency: Math.max(1, frequency) };
        result.push(entry);
      }
    });
    return result.slice(0, 500);
  }

  private async saveUserLexicon(): Promise<void> {
    if (!this.store) {
      return;
    }
    const values: string[] = this.userLexicon.map((entry: UserLexiconEntry) =>
      `${entry.code}\t${entry.word}\t${entry.frequency}`);
    try {
      await this.store.put('userLexicon', values);
      await this.store.flush();
    } catch (_) {
    }
  }

  private normalizeLexiconCode(code: string): string {
    let normalized: string = '';
    const lower: string = code.toLowerCase().replace('ü', 'v');
    for (let index: number = 0; index < lower.length; index++) {
      const character: string = lower[index];
      if ((character >= 'a' && character <= 'z') || character === 'v') {
        normalized += character;
      }
    }
    return normalized;
  }

  private async save(key: string, value: string | number | boolean): Promise<void> {
    this.publish();
    if (!this.store) {
      return;
    }
    try {
      await this.store.put(key, value);
      await this.store.flush();
    } catch (_) {
      // AppStorage already contains the current value; retry on the next change.
    }
  }

  private clamp(value: number, minimum: number, maximum: number): number {
    return Math.min(maximum, Math.max(minimum, value));
  }
}
