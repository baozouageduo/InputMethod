export enum InputMode {
  PINYIN_26 = 'pinyin26',
  PINYIN_9 = 'pinyin9',
  STROKE = 'stroke',
  ENGLISH = 'english'
}

export enum KeyboardPanel {
  KEYS = 'keys',
  EMOJI = 'emoji',
  CLIPBOARD = 'clipboard',
  HANDWRITING = 'handwriting',
  VOICE = 'voice',
  EDIT = 'edit'
}

export enum ChineseVariant {
  SIMPLIFIED = 'simplified',
  TRADITIONAL = 'traditional'
}

export interface ImeSettings {
  inputMode: InputMode
  chineseVariant: ChineseVariant
  fuzzyPinyin: boolean
  themeId: string
  keyboardHeightRatio: number
  candidateFontSize: number
  soundEnabled: boolean
  vibrationEnabled: boolean
  vibrationStrength: number
}

export const DEFAULT_SETTINGS: ImeSettings = {
  inputMode: InputMode.PINYIN_26,
  chineseVariant: ChineseVariant.SIMPLIFIED,
  fuzzyPinyin: true,
  themeId: 'mist',
  keyboardHeightRatio: 0.40,
  candidateFontSize: 20,
  soundEnabled: false,
  vibrationEnabled: true,
  vibrationStrength: 25
}

export interface ThemeDefinition {
  id: string
  name: string
  background: string
  toolbar: string
  keyBackground: string
  keyPressed: string
  keyText: string
  accent: string
  mutedText: string
  isDark: boolean
}

export interface ClipboardItem {
  id: string
  text: string
  createdAt: number
  pinned: boolean
  favorite: boolean
}

export interface UserLexiconEntry {
  code: string
  word: string
  frequency: number
}

