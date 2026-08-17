import { ClipboardManager } from '../model/ClipboardManager';
import { inputMethodEngine } from '@kit.IMEKit';
import { HapticFeedback } from '../model/HapticFeedback';
import { KeySoundManager } from '../model/KeySoundManager';
import { ChineseVariant, ClipboardItem, InputMode, KeyboardPanel, ThemeDefinition } from '../model/ImeTypes';
import { pinyinEngine } from '../model/PinyinEngine';
import { SettingsStore } from '../model/SettingsStore';
import { TraditionalConverter } from '../model/TraditionalConverter';
import { EMOJI_CATEGORIES, EmojiCategory, SYMBOL_GROUPS } from '../data/EmojiData';
import { findTheme, THEMES } from '../data/ThemeData';
import { InputClientService } from '../ime/InputClientService';
import {
  HandwritingRecognitionProvider,
  HandwritingStroke,
  RecognitionRegistry,
  VoiceRecognitionListener,
  VoiceRecognitionProvider
} from '../services/RecognitionProvider';

class KeyboardVoiceListener implements VoiceRecognitionListener {
  private partialCallback: (text: string) => void;
  private finalCallback: (text: string) => void;
  private errorCallback: (message: string) => void;

  constructor(
    partialCallback: (text: string) => void,
    finalCallback: (text: string) => void,
    errorCallback: (message: string) => void
  ) {
    this.partialCallback = partialCallback;
    this.finalCallback = finalCallback;
    this.errorCallback = errorCallback;
  }

  onPartial(text: string): void {
    this.partialCallback(text);
  }

  onFinal(text: string): void {
    this.finalCallback(text);
  }

  onError(message: string): void {
    this.errorCallback(message);
  }
}

@Component
struct KeyButton {
  @Prop label: string = '';
  @Prop hint: string = '';
  @Prop keyWidth: string = '9%';
  @Prop emphasized: boolean = false;
  @StorageLink('themeId') themeId: string = 'mist';
  @StorageLink('vibrationEnabled') vibrationEnabled: boolean = true;
  @StorageLink('vibrationStrength') vibrationStrength: number = 25;
  @StorageLink('soundEnabled') soundEnabled: boolean = false;
  onTap: () => void = () => {
  };

  private currentTheme(): ThemeDefinition {
    return findTheme(this.themeId);
  }

  build() {
    Column({ space: 1 }) {
      if (this.hint.length > 0) {
        Text(this.hint)
          .fontSize(9)
          .fontColor(this.currentTheme().mutedText)
          .maxLines(1)
      }
      Text(this.label)
        .fontSize(this.label.length > 3 ? 14 : 20)
        .fontWeight(this.emphasized ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.emphasized ? '#FFFFFF' : this.currentTheme().keyText)
        .maxLines(1)
    }
    .justifyContent(FlexAlign.Center)
    .width(this.keyWidth)
    .height('90%')
    .padding({ left: 2, right: 2 })
    .backgroundColor(this.emphasized ? this.currentTheme().accent : this.currentTheme().keyBackground)
    .borderRadius(8)
    .shadow({ radius: 2, color: '#22000000', offsetY: 1 })
    .onClick(() => {
      HapticFeedback.tap(this.vibrationEnabled, this.vibrationStrength);
      KeySoundManager.getInstance().play(this.soundEnabled);
      this.onTap();
    })
  }
}

@Component
struct ToolButton {
  @Prop label: string = '';
  @Prop selected: boolean = false;
  @StorageLink('themeId') themeId: string = 'mist';
  onTap: () => void = () => {
  };

  private currentTheme(): ThemeDefinition {
    return findTheme(this.themeId);
  }

  build() {
    Text(this.label)
      .fontSize(13)
      .fontWeight(this.selected ? FontWeight.Medium : FontWeight.Regular)
      .fontColor(this.selected ? '#FFFFFF' : this.currentTheme().keyText)
      .height(32)
      .padding({ left: 12, right: 12 })
      .textAlign(TextAlign.Center)
      .backgroundColor(this.selected ? this.currentTheme().accent : this.currentTheme().keyBackground)
      .borderRadius(16)
      .margin({ right: 6 })
      .onClick(() => this.onTap())
  }
}

@Entry
@Component
struct Keyboard {
  @StorageLink('inputMode') inputMode: InputMode = InputMode.PINYIN_26;
  @StorageLink('chineseVariant') chineseVariant: ChineseVariant = ChineseVariant.SIMPLIFIED;
  @StorageLink('fuzzyPinyin') fuzzyPinyin: boolean = true;
  @StorageLink('themeId') themeId: string = 'mist';
  @StorageLink('candidateFontSize') candidateFontSize: number = 20;
  @StorageLink('imeSessionGeneration') @Watch('onImeSessionGenerationChanged') imeSessionGeneration: number = 0;
  @StorageLink('imeActive') @Watch('onImeActiveChanged') imeActive: boolean = false;
  @StorageLink('imeInputPattern') @Watch('onImeInputPatternChanged') imeInputPattern: number = inputMethodEngine.PATTERN_NULL;
  @State panel: KeyboardPanel = KeyboardPanel.KEYS;
  @State composition: string = '';
  @State candidates: string[] = [];
  @State candidatePage: number = 0;
  @State uppercase: boolean = false;
  @State emojiCategoryIndex: number = 0;
  @State clipboardItems: ClipboardItem[] = [];
  @State handwritingCandidates: string[] = [];
  @State voiceMessage: string = '语音输入仅在安装离线识别模型后可用';
  @State voiceListening: boolean = false;
  @State strokes: HandwritingStroke[] = [];
  @State symbolLayout: boolean = false;
  @State symbolGroupIndex: number = 0;
  private currentStroke: HandwritingStroke | undefined = undefined;
  private canvasSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private canvasContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.canvasSettings);
  private inputClient: InputClientService = InputClientService.getInstance();
  private clipboard: ClipboardManager = ClipboardManager.getInstance();
  private qwertyTop: string[] = ['q','w','e','r','t','y','u','i','o','p'];
  private qwertyMiddle: string[] = ['a','s','d','f','g','h','j','k','l'];
  private qwertyBottom: string[] = ['z','x','c','v','b','n','m'];
  private numericDigits: string[] = ['1', '2', '3', '4', '5', '6', '7', '8', '9'];
  private symbolGroupNames: string[] = ['中文', '英文', '数学', '货币'];
  private t9Keys: string[][] = [
    ['1', ''], ['2', 'ABC'], ['3', 'DEF'],
    ['4', 'GHI'], ['5', 'JKL'], ['6', 'MNO'],
    ['7', 'PQRS'], ['8', 'TUV'], ['9', 'WXYZ'],
    ['*', '笔画'], ['0', '分隔'], ['#', '符号']
  ];

  aboutToAppear(): void {
    pinyinEngine.setFuzzyInitialsEnabled(this.fuzzyPinyin);
    this.refreshCandidates();
  }

  aboutToDisappear(): void {
    this.resetSessionState();
  }

  onBackPress(): boolean {
    if (this.symbolLayout) {
      this.symbolLayout = false;
      return true;
    }
    if (this.panel !== KeyboardPanel.KEYS) {
      this.returnToKeys();
      return true;
    }
    this.inputClient.hideKeyboard();
    return true;
  }

  private currentTheme(): ThemeDefinition {
    return findTheme(this.themeId);
  }

  private onImeSessionGenerationChanged(): void {
    this.resetSessionState();
  }

  private onImeActiveChanged(): void {
    if (!this.imeActive) {
      this.resetSessionState();
    }
  }

  private onImeInputPatternChanged(): void {
    this.composition = '';
    this.candidates = [];
    this.candidatePage = 0;
    this.symbolLayout = false;
    if (this.isSensitivePattern()) {
      this.clipboard.resetSession();
      this.clipboardItems = [];
      this.cancelVoice();
      this.panel = KeyboardPanel.KEYS;
    } else if (this.isNumericPattern()) {
      this.returnToKeys();
    }
  }

  private isSensitivePattern(): boolean {
    return this.imeInputPattern === inputMethodEngine.PATTERN_PASSWORD ||
      this.imeInputPattern === inputMethodEngine.PATTERN_PASSWORD_SCREEN_LOCK ||
      this.imeInputPattern === inputMethodEngine.PATTERN_PASSWORD_NUMBER ||
      this.imeInputPattern === inputMethodEngine.PATTERN_NEW_PASSWORD ||
      this.imeInputPattern === inputMethodEngine.PATTERN_ONE_TIME_CODE;
  }

  private isNumericPattern(): boolean {
    return this.imeInputPattern === inputMethodEngine.PATTERN_NUMBER ||
      this.imeInputPattern === inputMethodEngine.PATTERN_PHONE ||
      this.imeInputPattern === inputMethodEngine.PATTERN_DATETIME ||
      this.imeInputPattern === inputMethodEngine.PATTERN_PASSWORD_NUMBER ||
      this.imeInputPattern === inputMethodEngine.PATTERN_NUMBER_DECIMAL ||
      this.imeInputPattern === inputMethodEngine.PATTERN_ONE_TIME_CODE;
  }

  private isEmailPattern(): boolean {
    return this.imeInputPattern === inputMethodEngine.PATTERN_EMAIL;
  }

  private isUriPattern(): boolean {
    return this.imeInputPattern === inputMethodEngine.PATTERN_URI;
  }

  private numericAuxiliaryKey(): string {
    if (this.imeInputPattern === inputMethodEngine.PATTERN_PHONE) {
      return '+';
    }
    if (this.imeInputPattern === inputMethodEngine.PATTERN_DATETIME) {
      return '/';
    }
    if (this.imeInputPattern === inputMethodEngine.PATTERN_NUMBER_DECIMAL) {
      return '.';
    }
    return '';
  }

  private numericExtraKeys(): string[] {
    if (this.imeInputPattern === inputMethodEngine.PATTERN_PHONE) {
      return ['*', '#'];
    }
    if (this.imeInputPattern === inputMethodEngine.PATTERN_DATETIME) {
      return ['-', ':'];
    }
    if (this.imeInputPattern === inputMethodEngine.PATTERN_NUMBER_DECIMAL) {
      return ['-'];
    }
    return [];
  }

  private isDirectLatinPattern(): boolean {
    return this.isEmailPattern() || this.isUriPattern() ||
      this.imeInputPattern === inputMethodEngine.PATTERN_USER_NAME ||
      (this.isSensitivePattern() && !this.isNumericPattern());
  }

  private supportsCandidates(): boolean {
    return !this.isSensitivePattern() && !this.isNumericPattern() &&
      !this.isEmailPattern() && !this.isUriPattern() &&
      this.imeInputPattern !== inputMethodEngine.PATTERN_USER_NAME;
  }

  private resetSessionState(): void {
    this.clipboard.resetSession();
    this.clipboardItems = [];
    this.cancelVoice();
    this.panel = KeyboardPanel.KEYS;
    this.symbolLayout = false;
    this.composition = '';
    this.candidates = [];
    this.candidatePage = 0;
    this.uppercase = false;
    this.strokes = [];
    this.currentStroke = undefined;
    this.handwritingCandidates = [];
    this.canvasContext.clearRect(0, 0, 4096, 4096);
    this.voiceMessage = '语音输入仅在安装离线识别模型后可用';
  }

  private returnToKeys(): void {
    if (this.panel === KeyboardPanel.CLIPBOARD) {
      this.clipboard.stop();
    }
    if (this.panel === KeyboardPanel.VOICE) {
      this.cancelVoice();
    }
    this.panel = KeyboardPanel.KEYS;
  }

  private modeLabel(): string {
    switch (this.inputMode) {
      case InputMode.PINYIN_9:
        return '9键';
      case InputMode.STROKE:
        return '笔画';
      case InputMode.ENGLISH:
        return '英文';
      default:
        return '拼音';
    }
  }

  private setInputMode(mode: InputMode): void {
    this.inputMode = mode;
    this.returnToKeys();
    this.symbolLayout = false;
    this.composition = '';
    this.candidates = [];
    this.candidatePage = 0;
    SettingsStore.getInstance().setInputMode(mode);
  }

  private showPanel(panel: KeyboardPanel): void {
    if (this.isSensitivePattern() && panel !== KeyboardPanel.KEYS) {
      return;
    }
    const nextPanel: KeyboardPanel = this.panel === panel ? KeyboardPanel.KEYS : panel;
    if (this.panel === KeyboardPanel.CLIPBOARD && nextPanel !== KeyboardPanel.CLIPBOARD) {
      this.clipboard.stop();
    }
    if (this.panel === KeyboardPanel.VOICE && nextPanel !== KeyboardPanel.VOICE) {
      this.cancelVoice();
    }
    this.symbolLayout = false;
    this.panel = nextPanel;
    if (nextPanel === KeyboardPanel.CLIPBOARD && this.imeActive) {
      this.clipboard.start();
      this.refreshClipboard();
    }
  }

  private appendLetter(letter: string): void {
    if (this.isDirectLatinPattern()) {
      this.insertDirectText(this.uppercase ? letter.toUpperCase() : letter);
      return;
    }
    if (this.inputMode === InputMode.ENGLISH) {
      this.composition += this.uppercase ? letter.toUpperCase() : letter;
    } else {
      this.composition += letter.toLowerCase();
    }
    this.refreshCandidates();
  }

  private appendT9(digit: string): void {
    if (digit === '1') {
      this.insertPunctuation('，');
      return;
    }
    if (digit === '0') {
      this.commitComposition(true);
      return;
    }
    if (digit === '*') {
      this.setInputMode(InputMode.STROKE);
      return;
    }
    if (digit === '#') {
      this.openSymbolLayout();
      return;
    }
    this.composition += digit;
    this.refreshCandidates();
  }

  private appendStroke(code: string): void {
    this.composition += code;
    this.refreshCandidates();
  }

  private refreshCandidates(): void {
    if (!this.supportsCandidates()) {
      this.composition = '';
      this.candidates = [];
      this.candidatePage = 0;
      return;
    }
    pinyinEngine.setFuzzyInitialsEnabled(this.fuzzyPinyin);
    if (this.composition.length === 0) {
      this.candidates = [];
      this.candidatePage = 0;
      return;
    }
    let next: string[] = [];
    if (this.inputMode === InputMode.PINYIN_9) {
      next = pinyinEngine.getT9Candidates(this.composition, this.fuzzyPinyin, 64);
    } else if (this.inputMode === InputMode.STROKE) {
      next = pinyinEngine.getStrokeCandidates(this.composition, 64);
    } else if (this.inputMode === InputMode.ENGLISH) {
      next = pinyinEngine.getEnglishSuggestions(this.composition.toLowerCase(), 32);
    } else {
      next = pinyinEngine.getPinyinCandidates(this.composition, this.fuzzyPinyin, 64);
      const userCandidates: string[] = SettingsStore.getInstance().getUserCandidates(this.composition, 8);
      for (let index: number = userCandidates.length - 1; index >= 0; index--) {
        const userWord: string = userCandidates[index];
        const oldIndex: number = next.indexOf(userWord);
        if (oldIndex >= 0) {
          next.splice(oldIndex, 1);
        }
        next.unshift(userWord);
      }
      if (this.composition.length > 1 && next.indexOf(this.composition) < 0) {
        next.push(this.composition);
      }
    }
    if (this.chineseVariant === ChineseVariant.TRADITIONAL && this.inputMode !== InputMode.ENGLISH) {
      next = next.map((item: string) => TraditionalConverter.getInstance().toTraditional(item));
    }
    this.candidates = next;
    this.candidatePage = 0;
  }

  private visibleCandidates(): string[] {
    const start: number = this.candidatePage * 8;
    return this.candidates.slice(start, start + 8);
  }

  private previousCandidatePage(): void {
    this.candidatePage = Math.max(0, this.candidatePage - 1);
  }

  private nextCandidatePage(): void {
    const lastPage: number = Math.max(0, Math.ceil(this.candidates.length / 8) - 1);
    this.candidatePage = Math.min(lastPage, this.candidatePage + 1);
  }

  private chooseCandidate(text: string): void {
    if (!this.supportsCandidates()) {
      return;
    }
    this.inputClient.insertText(text);
    this.composition = '';
    let associations: string[] = pinyinEngine.getAssociations(text, 16);
    if (this.chineseVariant === ChineseVariant.TRADITIONAL) {
      associations = associations.map((item: string) => TraditionalConverter.getInstance().toTraditional(item));
    }
    this.candidates = associations;
    this.candidatePage = 0;
  }

  private commitComposition(withSpace: boolean = false): void {
    if (!this.supportsCandidates()) {
      if (withSpace && !this.isSensitivePattern()) {
        this.inputClient.insertText(' ');
      }
      return;
    }
    if (this.composition.length === 0) {
      if (withSpace) {
        this.inputClient.insertText(' ');
      }
      return;
    }
    const text: string = this.candidates.length > 0 ? this.candidates[0] : this.composition;
    this.inputClient.insertText(text).then(() => {
      if (withSpace) {
        this.inputClient.insertText(' ');
      }
    });
    this.composition = '';
    this.candidates = [];
    this.candidatePage = 0;
  }

  private backspace(): void {
    if (!this.supportsCandidates()) {
      this.inputClient.deleteBackward(1);
      return;
    }
    if (this.composition.length > 0) {
      this.composition = this.composition.substring(0, this.composition.length - 1);
      this.refreshCandidates();
    } else {
      this.inputClient.deleteBackward(1);
    }
  }

  private enter(): void {
    if (!this.supportsCandidates()) {
      this.inputClient.enter();
      return;
    }
    if (this.composition.length > 0) {
      const text: string = this.candidates.length > 0 ? this.candidates[0] : this.composition;
      this.inputClient.insertText(text).then(() => this.inputClient.enter());
      this.composition = '';
      this.candidates = [];
      return;
    }
    this.inputClient.enter();
  }

  private insertPunctuation(value: string): void {
    if (!this.supportsCandidates()) {
      this.insertDirectText(value);
      return;
    }
    if (this.composition.length > 0) {
      const text: string = this.candidates.length > 0 ? this.candidates[0] : this.composition;
      this.inputClient.insertText(text).then(() => this.inputClient.insertText(value));
      this.composition = '';
      this.candidates = [];
      return;
    }
    this.inputClient.insertText(value);
  }

  private insertDirectText(value: string): void {
    this.composition = '';
    this.candidates = [];
    this.candidatePage = 0;
    if (value.length > 0) {
      this.inputClient.insertText(value);
    }
  }

  private openSymbolLayout(): void {
    if (this.isNumericPattern()) {
      return;
    }
    if (this.composition.length > 0) {
      this.commitComposition(false);
    }
    this.returnToKeys();
    this.symbolLayout = true;
    this.symbolGroupIndex = 0;
  }

  private toggleVariant(): void {
    const next: ChineseVariant = this.chineseVariant === ChineseVariant.SIMPLIFIED ?
      ChineseVariant.TRADITIONAL : ChineseVariant.SIMPLIFIED;
    this.chineseVariant = next;
    SettingsStore.getInstance().setChineseVariant(next);
    this.refreshCandidates();
  }

  private cycleTheme(): void {
    let index: number = THEMES.findIndex((item: ThemeDefinition) => item.id === this.themeId);
    index = (index + 1) % THEMES.length;
    this.themeId = THEMES[index].id;
    SettingsStore.getInstance().setThemeId(this.themeId);
  }

  private refreshClipboard(): void {
    if (!this.imeActive || this.isSensitivePattern() || this.panel !== KeyboardPanel.CLIPBOARD) {
      return;
    }
    const generation: number = this.imeSessionGeneration;
    this.clipboard.captureSystemClipboard().then(() => {
      if (generation === this.imeSessionGeneration && this.imeActive &&
        !this.isSensitivePattern() && this.panel === KeyboardPanel.CLIPBOARD) {
        this.clipboardItems = this.clipboard.getItems();
      }
    });
  }

  private insertClipboardItem(item: ClipboardItem): void {
    if (this.isSensitivePattern()) {
      this.clipboard.resetSession();
      this.clipboardItems = [];
      this.returnToKeys();
      return;
    }
    this.inputClient.insertText(item.text);
    this.returnToKeys();
  }

  private togglePinned(item: ClipboardItem): void {
    this.clipboard.togglePinned(item.id);
    this.clipboardItems = this.clipboard.getItems();
  }

  private toggleFavorite(item: ClipboardItem): void {
    this.clipboard.toggleFavorite(item.id);
    this.clipboardItems = this.clipboard.getItems();
  }

  private clearClipboard(): void {
    this.clipboard.clearUnpinned();
    this.clipboardItems = this.clipboard.getItems();
  }

  private clearHandwriting(): void {
    this.strokes = [];
    this.currentStroke = undefined;
    this.handwritingCandidates = [];
    this.canvasContext.clearRect(0, 0, 4096, 4096);
  }

  private handleHandwritingTouch(event: TouchEvent): void {
    if (event.touches.length === 0) {
      return;
    }
    const x: number = event.touches[0].x;
    const y: number = event.touches[0].y;
    if (event.type === TouchType.Down) {
      this.currentStroke = { points: [{ x: x, y: y, timestamp: Date.now() }] };
      this.canvasContext.beginPath();
      this.canvasContext.moveTo(x, y);
    } else if (event.type === TouchType.Move && this.currentStroke !== undefined) {
      this.currentStroke.points.push({ x: x, y: y, timestamp: Date.now() });
      this.canvasContext.lineTo(x, y);
      this.canvasContext.stroke();
    } else if (event.type === TouchType.Up && this.currentStroke !== undefined) {
      const finished: HandwritingStroke = this.currentStroke;
      this.strokes = this.strokes.concat([finished]);
      this.currentStroke = undefined;
      const provider: HandwritingRecognitionProvider = RecognitionRegistry.getHandwritingProvider();
      const generation: number = this.imeSessionGeneration;
      provider.recognize(this.strokes, 'zh-CN').then((items: string[]) => {
        if (generation === this.imeSessionGeneration && this.imeActive &&
          !this.isSensitivePattern() && this.panel === KeyboardPanel.HANDWRITING) {
          this.handwritingCandidates = items;
        }
      });
    }
  }

  private startVoice(): void {
    if (!this.imeActive || this.isSensitivePattern()) {
      return;
    }
    const provider: VoiceRecognitionProvider = RecognitionRegistry.getVoiceProvider();
    if (!provider.isAvailable()) {
      this.voiceMessage = `${provider.getName()}。请通过 RecognitionRegistry 注入本地实现。`;
      return;
    }
    const generation: number = this.imeSessionGeneration;
    const listener: VoiceRecognitionListener = new KeyboardVoiceListener(
      (text: string): void => {
        if (generation === this.imeSessionGeneration && this.imeActive &&
          !this.isSensitivePattern() && this.panel === KeyboardPanel.VOICE) {
          this.voiceMessage = text;
        }
      },
      (text: string): void => {
        if (generation === this.imeSessionGeneration && this.imeActive &&
          !this.isSensitivePattern() && this.panel === KeyboardPanel.VOICE) {
          this.voiceListening = false;
          this.voiceMessage = text;
          this.inputClient.insertText(text);
        }
      },
      (message: string): void => {
        if (generation === this.imeSessionGeneration && this.imeActive &&
          !this.isSensitivePattern() && this.panel === KeyboardPanel.VOICE) {
          this.voiceListening = false;
          this.voiceMessage = message;
        }
      }
    );
    this.voiceListening = true;
    this.voiceMessage = '正在聆听…';
    provider.start('zh-CN', listener).catch(() => {
      this.voiceListening = false;
      this.voiceMessage = '无法启动离线语音识别';
    });
  }

  private stopVoice(): void {
    RecognitionRegistry.getVoiceProvider().stop();
    this.voiceListening = false;
  }

  private cancelVoice(): void {
    const provider: VoiceRecognitionProvider = RecognitionRegistry.getVoiceProvider();
    provider.stop();
    provider.cancel();
    this.voiceListening = false;
  }

  private clearEditor(): void {
    this.inputClient.selectAll().then(() => this.inputClient.deleteBackward(1));
  }

  @Builder
  imeToolbar() {
    Row() {
      Scroll() {
        Row() {
          if (this.isSensitivePattern()) {
            ToolButton({ label: '安全输入', selected: true })
          } else {
            ToolButton({ label: this.modeLabel(), selected: this.panel === KeyboardPanel.KEYS, onTap: () => this.setInputMode(
              this.inputMode === InputMode.PINYIN_26 ? InputMode.PINYIN_9 :
                this.inputMode === InputMode.PINYIN_9 ? InputMode.STROKE :
                  this.inputMode === InputMode.STROKE ? InputMode.ENGLISH : InputMode.PINYIN_26) })
            ToolButton({ label: '表情', selected: this.panel === KeyboardPanel.EMOJI, onTap: () => this.showPanel(KeyboardPanel.EMOJI) })
            ToolButton({ label: '剪贴板', selected: this.panel === KeyboardPanel.CLIPBOARD, onTap: () => this.showPanel(KeyboardPanel.CLIPBOARD) })
            ToolButton({ label: '手写', selected: this.panel === KeyboardPanel.HANDWRITING, onTap: () => this.showPanel(KeyboardPanel.HANDWRITING) })
            ToolButton({ label: '语音', selected: this.panel === KeyboardPanel.VOICE, onTap: () => this.showPanel(KeyboardPanel.VOICE) })
            ToolButton({ label: '编辑', selected: this.panel === KeyboardPanel.EDIT, onTap: () => this.showPanel(KeyboardPanel.EDIT) })
            if (this.inputMode !== InputMode.ENGLISH) {
              ToolButton({ label: this.chineseVariant === ChineseVariant.SIMPLIFIED ? '简' : '繁', onTap: () => this.toggleVariant() })
            }
          }
          ToolButton({ label: '换肤', onTap: () => this.cycleTheme() })
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .layoutWeight(1)
      Text('⌄')
        .fontSize(22)
        .fontColor(this.currentTheme().keyText)
        .width(38)
        .height(34)
        .textAlign(TextAlign.Center)
        .onClick(() => this.inputClient.hideKeyboard())
    }
    .height(42)
    .padding({ left: 6, right: 4, top: 4, bottom: 4 })
    .backgroundColor(this.currentTheme().toolbar)
  }

  @Builder
  candidateBar() {
    Row() {
      Text(this.composition.length > 0 ? this.composition : ' ')
        .fontSize(13)
        .fontColor(this.currentTheme().accent)
        .maxLines(1)
        .width('18%')
        .padding({ left: 8 })
      Text('‹')
        .fontSize(22)
        .fontColor(this.candidatePage > 0 ? this.currentTheme().keyText : this.currentTheme().mutedText)
        .width(28)
        .textAlign(TextAlign.Center)
        .onClick(() => this.previousCandidatePage())
      Scroll() {
        Row({ space: 4 }) {
          ForEach(this.visibleCandidates(), (item: string) => {
            Text(item)
              .fontSize(this.candidateFontSize)
              .fontColor(this.currentTheme().keyText)
              .height(40)
              .padding({ left: 12, right: 12 })
              .textAlign(TextAlign.Center)
              .backgroundColor(this.currentTheme().keyBackground)
              .borderRadius(8)
              .onClick(() => this.chooseCandidate(item))
          }, (item: string) => item)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .layoutWeight(1)
      Text('›')
        .fontSize(22)
        .fontColor((this.candidatePage + 1) * 8 < this.candidates.length ? this.currentTheme().keyText : this.currentTheme().mutedText)
        .width(28)
        .textAlign(TextAlign.Center)
        .onClick(() => this.nextCandidatePage())
    }
    .height(48)
    .padding({ left: 2, right: 2, top: 4, bottom: 4 })
    .backgroundColor(this.currentTheme().toolbar)
    .border({ width: { bottom: 0.5 }, color: '#22000000' })
  }

  @Builder
  qwertyKeyboard() {
    Column() {
      Row() {
        ForEach(this.qwertyTop, (key: string) => {
          KeyButton({ label: this.uppercase && (this.inputMode === InputMode.ENGLISH || this.isDirectLatinPattern()) ? key.toUpperCase() : key, keyWidth: '9.2%', onTap: () => this.appendLetter(key) })
        }, (key: string) => key)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .layoutWeight(1)
      Row() {
        ForEach(this.qwertyMiddle, (key: string) => {
          KeyButton({ label: this.uppercase && (this.inputMode === InputMode.ENGLISH || this.isDirectLatinPattern()) ? key.toUpperCase() : key, keyWidth: '9.6%', onTap: () => this.appendLetter(key) })
        }, (key: string) => key)
      }
      .width('92%')
      .justifyContent(FlexAlign.SpaceBetween)
      .layoutWeight(1)
      Row() {
        KeyButton({ label: this.uppercase ? '⇧' : '⇧', keyWidth: '12%', onTap: () => { this.uppercase = !this.uppercase } })
        ForEach(this.qwertyBottom, (key: string) => {
          KeyButton({ label: this.uppercase && (this.inputMode === InputMode.ENGLISH || this.isDirectLatinPattern()) ? key.toUpperCase() : key, keyWidth: '9.3%', onTap: () => this.appendLetter(key) })
        }, (key: string) => key)
        KeyButton({ label: '⌫', keyWidth: '12%', onTap: () => this.backspace() })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .layoutWeight(1)
      Row() {
        if (this.isEmailPattern()) {
          KeyButton({ label: '123', keyWidth: '14%', onTap: () => this.openSymbolLayout() })
          KeyButton({ label: '@', keyWidth: '12%', onTap: () => this.insertDirectText('@') })
          KeyButton({ label: '.', keyWidth: '12%', onTap: () => this.insertDirectText('.') })
          KeyButton({ label: '_', keyWidth: '12%', onTap: () => this.insertDirectText('_') })
          KeyButton({ label: '-', keyWidth: '12%', onTap: () => this.insertDirectText('-') })
          KeyButton({ label: '↵', keyWidth: '20%', emphasized: true, onTap: () => this.enter() })
        } else if (this.isUriPattern()) {
          KeyButton({ label: '123', keyWidth: '14%', onTap: () => this.openSymbolLayout() })
          KeyButton({ label: '/', keyWidth: '11%', onTap: () => this.insertDirectText('/') })
          KeyButton({ label: ':', keyWidth: '11%', onTap: () => this.insertDirectText(':') })
          KeyButton({ label: '.com', keyWidth: '20%', onTap: () => this.insertDirectText('.com') })
          KeyButton({ label: '-', keyWidth: '11%', onTap: () => this.insertDirectText('-') })
          KeyButton({ label: '↵', keyWidth: '20%', emphasized: true, onTap: () => this.enter() })
        } else if (this.isDirectLatinPattern()) {
          KeyButton({ label: '123', keyWidth: '14%', onTap: () => this.openSymbolLayout() })
          KeyButton({ label: '@', keyWidth: '12%', onTap: () => this.insertDirectText('@') })
          KeyButton({ label: '.', keyWidth: '12%', onTap: () => this.insertDirectText('.') })
          KeyButton({ label: '_', keyWidth: '12%', onTap: () => this.insertDirectText('_') })
          KeyButton({ label: '-', keyWidth: '12%', onTap: () => this.insertDirectText('-') })
          KeyButton({ label: '↵', keyWidth: '20%', emphasized: true, onTap: () => this.enter() })
        } else {
          KeyButton({ label: '123', keyWidth: '15%', onTap: () => this.openSymbolLayout() })
          KeyButton({ label: this.inputMode === InputMode.ENGLISH ? ',' : '，', keyWidth: '10%', onTap: () => this.insertPunctuation(this.inputMode === InputMode.ENGLISH ? ',' : '，') })
          KeyButton({ label: this.inputMode === InputMode.ENGLISH ? 'English' : '空格', keyWidth: '42%', onTap: () => this.commitComposition(true) })
          KeyButton({ label: this.inputMode === InputMode.ENGLISH ? '.' : '。', keyWidth: '10%', onTap: () => this.insertPunctuation(this.inputMode === InputMode.ENGLISH ? '.' : '。') })
          KeyButton({ label: '↵', keyWidth: '17%', emphasized: true, onTap: () => this.enter() })
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 6, right: 6, top: 2, bottom: 4 })
  }

  @Builder
  numericKeyboard() {
    Column() {
      ForEach([0, 1, 2], (row: number) => {
        Row() {
          ForEach(this.numericDigits.slice(row * 3, row * 3 + 3), (digit: string) => {
            KeyButton({ label: digit, keyWidth: '31.5%', onTap: () => this.insertDirectText(digit) })
          }, (digit: string) => digit)
        }
        .justifyContent(FlexAlign.SpaceBetween)
        .width('100%')
        .layoutWeight(1)
      }, (row: number) => `${row}`)
      Row() {
        KeyButton({ label: this.numericAuxiliaryKey(), keyWidth: '31.5%', onTap: () => this.insertDirectText(this.numericAuxiliaryKey()) })
        KeyButton({ label: '0', keyWidth: '31.5%', onTap: () => this.insertDirectText('0') })
        KeyButton({ label: '⌫', keyWidth: '31.5%', onTap: () => this.inputClient.deleteBackward(1) })
      }
      .justifyContent(FlexAlign.SpaceBetween)
      .width('100%')
      .layoutWeight(1)
      Row() {
        ForEach(this.numericExtraKeys(), (key: string) => {
          KeyButton({ label: key, keyWidth: '22%', onTap: () => this.insertDirectText(key) })
        }, (key: string) => key)
        KeyButton({ label: '↵', keyWidth: this.numericExtraKeys().length > 0 ? '48%' : '100%', emphasized: true, onTap: () => this.inputClient.enter() })
      }
      .justifyContent(FlexAlign.SpaceBetween)
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 8, right: 8, top: 2, bottom: 4 })
  }

  @Builder
  symbolKeyboard() {
    Column() {
      Scroll() {
        Row() {
          ForEach(this.symbolGroupNames, (name: string, index: number) => {
            ToolButton({ label: name, selected: index === this.symbolGroupIndex, onTap: () => { this.symbolGroupIndex = index } })
          }, (name: string) => name)
        }
      }
      .height(40)
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      Row() {
        ForEach(['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'], (digit: string) => {
          KeyButton({ label: digit, keyWidth: '9.2%', onTap: () => this.insertDirectText(digit) })
        }, (digit: string) => digit)
      }
      .height(50)
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      Scroll() {
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          ForEach(SYMBOL_GROUPS[this.symbolGroupIndex], (item: string) => {
            Text(item)
              .fontSize(item.length > 3 ? 15 : 22)
              .fontColor(this.currentTheme().keyText)
              .width('12.5%')
              .height(44)
              .textAlign(TextAlign.Center)
              .onClick(() => this.insertDirectText(item))
          }, (item: string) => item)
        }
      }
      .layoutWeight(1)
      Row() {
        KeyButton({ label: 'ABC', keyWidth: '18%', onTap: () => { this.symbolLayout = false } })
        KeyButton({ label: '空格', keyWidth: '54%', onTap: () => this.insertDirectText(' ') })
        KeyButton({ label: '⌫', keyWidth: '22%', onTap: () => this.inputClient.deleteBackward(1) })
      }
      .height(50)
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 8, right: 8 })
  }

  @Builder
  t9Keyboard() {
    Column() {
      ForEach([0, 1, 2, 3], (row: number) => {
        Row() {
          ForEach(this.t9Keys.slice(row * 3, row * 3 + 3), (item: string[]) => {
            KeyButton({ label: item[0], hint: item[1], keyWidth: '31.5%', onTap: () => this.appendT9(item[0]) })
          }, (item: string[]) => item[0])
        }
        .justifyContent(FlexAlign.SpaceBetween)
        .width('100%')
        .layoutWeight(1)
      }, (row: number) => `${row}`)
      Row() {
        KeyButton({ label: '26键', keyWidth: '20%', onTap: () => this.setInputMode(InputMode.PINYIN_26) })
        KeyButton({ label: '空格', keyWidth: '48%', onTap: () => this.commitComposition(true) })
        KeyButton({ label: '⌫', keyWidth: '14%', onTap: () => this.backspace() })
        KeyButton({ label: '↵', keyWidth: '14%', emphasized: true, onTap: () => this.enter() })
      }
      .justifyContent(FlexAlign.SpaceBetween)
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 8, right: 8, top: 2, bottom: 4 })
  }

  @Builder
  strokeKeyboard() {
    Column() {
      Row() {
        KeyButton({ label: '一', hint: '横', keyWidth: '18%', onTap: () => this.appendStroke('h') })
        KeyButton({ label: '丨', hint: '竖', keyWidth: '18%', onTap: () => this.appendStroke('s') })
        KeyButton({ label: '丿', hint: '撇', keyWidth: '18%', onTap: () => this.appendStroke('p') })
        KeyButton({ label: '丶', hint: '捺', keyWidth: '18%', onTap: () => this.appendStroke('n') })
        KeyButton({ label: '乛', hint: '折', keyWidth: '18%', onTap: () => this.appendStroke('z') })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .layoutWeight(2)
      Row() {
        Text('请按汉字书写顺序依次输入笔画')
          .fontSize(15)
          .fontColor(this.currentTheme().mutedText)
          .layoutWeight(1)
        KeyButton({ label: '⌫', keyWidth: '18%', onTap: () => this.backspace() })
      }
      .width('100%')
      .layoutWeight(1)
      Row() {
        KeyButton({ label: '9键', keyWidth: '18%', onTap: () => this.setInputMode(InputMode.PINYIN_9) })
        KeyButton({ label: '空格', keyWidth: '52%', onTap: () => this.commitComposition(true) })
        KeyButton({ label: '↵', keyWidth: '24%', emphasized: true, onTap: () => this.enter() })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding(8)
  }

  @Builder
  emojiPanel() {
    Column() {
      Scroll() {
        Row() {
          ForEach(EMOJI_CATEGORIES, (category: EmojiCategory, index: number) => {
            ToolButton({ label: category.name, selected: index === this.emojiCategoryIndex, onTap: () => { this.emojiCategoryIndex = index } })
          }, (category: EmojiCategory) => category.id)
        }
      }
      .height(40)
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      Scroll() {
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          ForEach(EMOJI_CATEGORIES[this.emojiCategoryIndex].items, (item: string) => {
            Text(item)
              .fontSize(item.length > 4 ? 14 : 26)
              .fontColor(this.currentTheme().keyText)
              .width('12.5%')
              .height(48)
              .textAlign(TextAlign.Center)
              .onClick(() => this.inputClient.insertText(item))
          }, (item: string) => item)
        }
      }
      .layoutWeight(1)
      Row() {
        KeyButton({ label: 'ABC', keyWidth: '18%', onTap: () => { this.panel = KeyboardPanel.KEYS } })
        KeyButton({ label: '空格', keyWidth: '54%', onTap: () => this.inputClient.insertText(' ') })
        KeyButton({ label: '⌫', keyWidth: '22%', onTap: () => this.inputClient.deleteBackward(1) })
      }
      .height(50)
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 8, right: 8 })
  }

  @Builder
  clipboardPanel() {
    Column() {
      Row() {
        Text('最近剪贴板仅保存在当前输入法进程中')
          .fontSize(13)
          .fontColor(this.currentTheme().mutedText)
          .layoutWeight(1)
        Text('刷新')
          .fontSize(14)
          .fontColor(this.currentTheme().accent)
          .padding(8)
          .onClick(() => this.refreshClipboard())
        Text('清理')
          .fontSize(14)
          .fontColor(this.currentTheme().accent)
          .padding(8)
          .onClick(() => this.clearClipboard())
      }
      .height(42)
      if (this.clipboardItems.length === 0) {
        Column({ space: 8 }) {
          Text('剪贴板暂无文本')
            .fontSize(18)
            .fontColor(this.currentTheme().keyText)
          Text('复制文本后返回这里即可粘贴')
            .fontSize(13)
            .fontColor(this.currentTheme().mutedText)
        }
        .justifyContent(FlexAlign.Center)
        .layoutWeight(1)
      } else {
        List({ space: 6 }) {
          ForEach(this.clipboardItems, (item: ClipboardItem) => {
            ListItem() {
              Row() {
                Text(item.text)
                  .fontSize(15)
                  .fontColor(this.currentTheme().keyText)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1)
                  .onClick(() => this.insertClipboardItem(item))
                Text(item.pinned ? '取消置顶' : '置顶')
                  .fontSize(12)
                  .fontColor(this.currentTheme().accent)
                  .padding(6)
                  .onClick(() => this.togglePinned(item))
                Text(item.favorite ? '★' : '☆')
                  .fontSize(20)
                  .fontColor(this.currentTheme().accent)
                  .padding(6)
                  .onClick(() => this.toggleFavorite(item))
              }
              .padding(8)
              .backgroundColor(this.currentTheme().keyBackground)
              .borderRadius(8)
            }
          }, (item: ClipboardItem) => item.id)
        }
        .layoutWeight(1)
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 8, right: 8, bottom: 6 })
  }

  @Builder
  handwritingPanel() {
    Column() {
      Row() {
        Text('手写区')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.currentTheme().keyText)
          .layoutWeight(1)
        Text(RecognitionRegistry.getHandwritingProvider().isAvailable() ? '离线模型已连接' : '基础笔画候选')
          .fontSize(12)
          .fontColor(this.currentTheme().mutedText)
        Text('清除')
          .fontSize(14)
          .fontColor(this.currentTheme().accent)
          .padding(8)
          .onClick(() => this.clearHandwriting())
      }
      .height(38)
      Row() {
        Canvas(this.canvasContext)
          .width('72%')
          .height('100%')
          .backgroundColor(this.currentTheme().keyBackground)
          .borderRadius(10)
          .onReady(() => {
            this.canvasContext.lineWidth = 4;
            this.canvasContext.lineCap = 'round';
            this.canvasContext.lineJoin = 'round';
            this.canvasContext.strokeStyle = this.currentTheme().keyText;
          })
          .onTouch((event: TouchEvent) => this.handleHandwritingTouch(event))
        Scroll() {
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(this.handwritingCandidates, (item: string) => {
              Text(item)
                .fontSize(24)
                .fontColor(this.currentTheme().keyText)
                .width('50%')
                .height(44)
                .textAlign(TextAlign.Center)
                .onClick(() => {
                  this.inputClient.insertText(item);
                  this.clearHandwriting();
                })
            }, (item: string) => item)
          }
        }
        .width('26%')
        .height('100%')
        .margin({ left: 6 })
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .padding({ left: 8, right: 8, bottom: 6 })
  }

  @Builder
  voicePanel() {
    Column({ space: 16 }) {
      Text(this.voiceListening ? '●' : '🎙')
        .fontSize(42)
        .fontColor(this.voiceListening ? '#E84040' : this.currentTheme().accent)
      Text(this.voiceMessage)
        .fontSize(16)
        .fontColor(this.currentTheme().keyText)
        .textAlign(TextAlign.Center)
        .maxLines(3)
      Text('语音数据默认只交给已注册的本地 RecognitionProvider')
        .fontSize(12)
        .fontColor(this.currentTheme().mutedText)
        .textAlign(TextAlign.Center)
      Row({ space: 12 }) {
        Button(this.voiceListening ? '停止' : '开始普通话识别')
          .fontSize(15)
          .backgroundColor(this.currentTheme().accent)
          .onClick(() => this.voiceListening ? this.stopVoice() : this.startVoice())
        Button('返回键盘')
          .fontSize(15)
          .backgroundColor(this.currentTheme().keyBackground)
          .fontColor(this.currentTheme().keyText)
          .onClick(() => { this.panel = KeyboardPanel.KEYS })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .padding(20)
  }

  @Builder
  editPanel() {
    Column({ space: 8 }) {
      Row() {
        KeyButton({ label: '←', hint: '左移', keyWidth: '23%', onTap: () => this.inputClient.moveCursorLeft() })
        KeyButton({ label: '↑', hint: '上移', keyWidth: '23%', onTap: () => this.inputClient.moveCursorUp() })
        KeyButton({ label: '↓', hint: '下移', keyWidth: '23%', onTap: () => this.inputClient.moveCursorDown() })
        KeyButton({ label: '→', hint: '右移', keyWidth: '23%', onTap: () => this.inputClient.moveCursorRight() })
      }
      .height('30%')
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      Row() {
        KeyButton({ label: '全选', keyWidth: '23%', onTap: () => this.inputClient.selectAll() })
        KeyButton({ label: '复制', keyWidth: '23%', onTap: () => this.inputClient.copy() })
        KeyButton({ label: '剪切', keyWidth: '23%', onTap: () => this.inputClient.cut() })
        KeyButton({ label: '粘贴', keyWidth: '23%', onTap: () => this.inputClient.paste() })
      }
      .height('30%')
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      Row() {
        KeyButton({ label: '向前删', keyWidth: '23%', onTap: () => this.inputClient.deleteForward(1) })
        KeyButton({ label: '清空', keyWidth: '23%', onTap: () => this.clearEditor() })
        KeyButton({ label: '返回', keyWidth: '23%', onTap: () => { this.panel = KeyboardPanel.KEYS } })
        KeyButton({ label: '收起', keyWidth: '23%', emphasized: true, onTap: () => this.inputClient.hideKeyboard() })
      }
      .height('30%')
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
    }
    .width('100%')
    .height('100%')
    .padding(10)
  }

  build() {
    Column() {
      this.imeToolbar()
      if (this.supportsCandidates()) {
        this.candidateBar()
      }
      Column() {
        if (this.panel === KeyboardPanel.EMOJI) {
          this.emojiPanel()
        } else if (this.panel === KeyboardPanel.CLIPBOARD) {
          this.clipboardPanel()
        } else if (this.panel === KeyboardPanel.HANDWRITING) {
          this.handwritingPanel()
        } else if (this.panel === KeyboardPanel.VOICE) {
          this.voicePanel()
        } else if (this.panel === KeyboardPanel.EDIT) {
          this.editPanel()
        } else if (this.isNumericPattern()) {
          this.numericKeyboard()
        } else if (this.symbolLayout) {
          this.symbolKeyboard()
        } else if (this.inputMode === InputMode.PINYIN_9) {
          this.t9Keyboard()
        } else if (this.inputMode === InputMode.STROKE) {
          this.strokeKeyboard()
        } else {
          this.qwertyKeyboard()
        }
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.currentTheme().background)
  }
}
