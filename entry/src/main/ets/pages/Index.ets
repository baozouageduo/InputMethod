import { THEMES, findTheme } from '../data/ThemeData';
import { ChineseVariant, InputMode, ThemeDefinition, UserLexiconEntry } from '../model/ImeTypes';
import { SettingsStore } from '../model/SettingsStore';

const PAGE_BACKGROUND: string = '#F4F6FA';
const CARD_BACKGROUND: string = '#FFFFFFFF';
const TEXT_PRIMARY: string = '#172033';
const TEXT_SECONDARY: string = '#667085';
const ACCENT: string = '#3267E3';
const ACCENT_SOFT: string = '#EDF3FF';
const BORDER: string = '#E4E9F2';
const SURFACE_MUTED: string = '#F7F9FC';
const SUCCESS: string = '#16825D';
const CHOOSER_COMMAND: string =
  'hdc shell aa start ability -a InputMethod -b cn.openharmony.inputmethodchoosedialog';
const IME_ID: string = 'com.example.inputmethod/ImeExtensionAbility';

@Entry
@Component
struct Index {
  @StorageLink('inputMode') private inputMode: InputMode = InputMode.PINYIN_26;
  @StorageLink('chineseVariant') private chineseVariant: ChineseVariant = ChineseVariant.SIMPLIFIED;
  @StorageLink('fuzzyPinyin') private fuzzyPinyin: boolean = true;
  @StorageLink('themeId') private themeId: string = 'mist';
  @StorageLink('keyboardHeightRatio') private keyboardHeightRatio: number = 0.40;
  @StorageLink('candidateFontSize') private candidateFontSize: number = 20;
  @StorageLink('soundEnabled') private soundEnabled: boolean = false;
  @StorageLink('vibrationEnabled') private vibrationEnabled: boolean = true;
  @StorageLink('vibrationStrength') private vibrationStrength: number = 25;
  @State private customPinyin: string = '';
  @State private customWord: string = '';
  @State private lexiconMessage: string = '';
  @State private userLexicon: UserLexiconEntry[] = [];

  private readonly store: SettingsStore = SettingsStore.getInstance();
  private readonly inputModes: InputMode[] = [
    InputMode.PINYIN_26,
    InputMode.PINYIN_9,
    InputMode.STROKE,
    InputMode.ENGLISH
  ];

  aboutToAppear(): void {
    const settings = this.store.getSettings();
    this.inputMode = settings.inputMode;
    this.chineseVariant = settings.chineseVariant;
    this.fuzzyPinyin = settings.fuzzyPinyin;
    this.themeId = settings.themeId;
    this.keyboardHeightRatio = settings.keyboardHeightRatio;
    this.candidateFontSize = settings.candidateFontSize;
    this.soundEnabled = settings.soundEnabled;
    this.vibrationEnabled = settings.vibrationEnabled;
    this.vibrationStrength = settings.vibrationStrength;
    this.refreshUserLexicon();
  }

  private persist(task: Promise<void>): void {
    task.catch((error: Error) => {
      console.error(`Failed to save IME settings: ${error.message}`);
    });
  }

  private selectInputMode(value: InputMode): void {
    this.inputMode = value;
    this.persist(this.store.setInputMode(value));
  }

  private selectChineseVariant(value: ChineseVariant): void {
    this.chineseVariant = value;
    this.persist(this.store.setChineseVariant(value));
  }

  private updateFuzzyPinyin(value: boolean): void {
    this.fuzzyPinyin = value;
    this.persist(this.store.setFuzzyPinyin(value));
  }

  private selectTheme(value: string): void {
    this.themeId = value;
    this.persist(this.store.setThemeId(value));
  }

  private updateKeyboardHeight(value: number, mode: SliderChangeMode): void {
    this.keyboardHeightRatio = Math.round(value) / 100;
    if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
      this.persist(this.store.setKeyboardHeightRatio(this.keyboardHeightRatio));
    }
  }

  private updateCandidateFontSize(value: number, mode: SliderChangeMode): void {
    this.candidateFontSize = Math.round(value);
    if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
      this.persist(this.store.setCandidateFontSize(this.candidateFontSize));
    }
  }

  private updateSound(value: boolean): void {
    this.soundEnabled = value;
    this.persist(this.store.setSoundEnabled(value));
  }

  private updateVibration(value: boolean): void {
    this.vibrationEnabled = value;
    this.persist(this.store.setVibrationEnabled(value));
  }

  private updateVibrationStrength(value: number, mode: SliderChangeMode): void {
    this.vibrationStrength = Math.round(value);
    if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
      this.persist(this.store.setVibrationStrength(this.vibrationStrength));
    }
  }

  private refreshUserLexicon(): void {
    this.userLexicon = this.store.getUserLexicon();
  }

  private addUserLexiconEntry(): void {
    this.store.addUserWord(this.customPinyin, this.customWord).then((added: boolean) => {
      if (added) {
        this.lexiconMessage = '已加入个人词库';
        this.customPinyin = '';
        this.customWord = '';
        this.refreshUserLexicon();
      } else {
        this.lexiconMessage = '请输入有效拼音和不超过 32 个字符的词语';
      }
    });
  }

  private removeUserLexiconEntry(entry: UserLexiconEntry): void {
    this.store.removeUserWord(entry.code, entry.word).then(() => {
      this.lexiconMessage = '已删除';
      this.refreshUserLexicon();
    });
  }

  private inputModeName(mode: InputMode): string {
    switch (mode) {
      case InputMode.PINYIN_26:
        return '26 键拼音';
      case InputMode.PINYIN_9:
        return '九宫格拼音';
      case InputMode.STROKE:
        return '笔画输入';
      case InputMode.ENGLISH:
        return '英文输入';
      default:
        return '26 键拼音';
    }
  }

  private inputModeDescription(mode: InputMode): string {
    switch (mode) {
      case InputMode.PINYIN_26:
        return '完整字母键盘';
      case InputMode.PINYIN_9:
        return '单手高效输入';
      case InputMode.STROKE:
        return '横竖撇捺折';
      case InputMode.ENGLISH:
        return '英文与数字';
      default:
        return '';
    }
  }

  private heightText(): string {
    return `${Math.round(this.keyboardHeightRatio * 100)}%`;
  }

  @Builder
  private PageHeader() {
    Row({ space: 14 }) {
      Column() {
        Text('文')
          .fontSize(22)
          .fontWeight(700)
          .fontColor(Color.White)
      }
      .width(50)
      .height(50)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(ACCENT)
      .borderRadius(16)

      Column({ space: 3 }) {
        Text('OpenHarmony 输入法')
          .fontSize(25)
          .fontWeight(700)
          .fontColor(TEXT_PRIMARY)
        Text('轻量、顺手，所有偏好都保存在本机')
          .fontSize(14)
          .fontColor(TEXT_SECONDARY)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text('自动保存')
        .fontSize(12)
        .fontWeight(600)
        .fontColor(SUCCESS)
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .backgroundColor('#EAF8F2')
        .borderRadius(14)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  private SectionHeader(title: string, description: string) {
    Column({ space: 5 }) {
      Text(title)
        .fontSize(18)
        .fontWeight(700)
        .fontColor(TEXT_PRIMARY)
      Text(description)
        .fontSize(13)
        .fontColor(TEXT_SECONDARY)
        .lineHeight(19)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private ActivationCard() {
    Column({ space: 15 }) {
      Row() {
        Column({ space: 5 }) {
          Text('启用输入法')
            .fontSize(18)
            .fontWeight(700)
            .fontColor(TEXT_PRIMARY)
          Text('首次使用需要在系统界面确认')
            .fontSize(13)
            .fontColor(TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('需要确认')
          .fontSize(12)
          .fontWeight(600)
          .fontColor('#A15C00')
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .backgroundColor('#FFF3DC')
          .borderRadius(12)
      }
      .width('100%')

      Column({ space: 7 }) {
        Text('系统设置路径')
          .fontSize(12)
          .fontWeight(600)
          .fontColor(ACCENT)
        Text('设置  ›  系统和更新  ›  语言和输入法  ›  当前输入法')
          .fontSize(14)
          .fontColor(TEXT_PRIMARY)
          .lineHeight(21)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(12)
      .backgroundColor(ACCENT_SOFT)
      .borderRadius(14)

      Column({ space: 7 }) {
        Text('调试设备：打开系统官方输入法选择器')
          .fontSize(12)
          .fontWeight(600)
          .fontColor(TEXT_SECONDARY)
        Text(CHOOSER_COMMAND)
          .fontSize(12)
          .fontFamily('monospace')
          .fontColor(TEXT_PRIMARY)
          .lineHeight(18)
          .wordBreak(WordBreak.BREAK_ALL)
        Text(`在列表中选择本应用（${IME_ID}）。部分系统镜像的 ime enable/switch 命令参数可能不同。`)
          .fontSize(12)
          .fontColor(TEXT_SECONDARY)
          .lineHeight(18)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(12)
      .backgroundColor(SURFACE_MUTED)
      .borderRadius(14)
    }
    .width('100%')
    .padding(18)
    .backgroundColor(CARD_BACKGROUND)
    .borderRadius(20)
    .border({ width: 1, color: BORDER })
    .shadow({ radius: 16, color: '#0A1B2B4A', offsetX: 0, offsetY: 5 })
  }

  @Builder
  private SummaryItem(label: string, value: string) {
    Column({ space: 5 }) {
      Text(label)
        .fontSize(12)
        .fontColor(TEXT_SECONDARY)
      Text(value)
        .fontSize(16)
        .fontWeight(700)
        .fontColor(TEXT_PRIMARY)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(12)
    .backgroundColor(SURFACE_MUTED)
    .borderRadius(14)
  }

  @Builder
  private StatusCard() {
    Column({ space: 15 }) {
      Row() {
        Column({ space: 5 }) {
          Text('配置状态')
            .fontSize(18)
            .fontWeight(700)
            .fontColor(TEXT_PRIMARY)
          Text('系统启用状态由输入法选择器管理')
            .fontSize(13)
            .fontColor(TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row({ space: 6 }) {
          Circle()
            .width(7)
            .height(7)
            .fill(SUCCESS)
          Text('设置就绪')
            .fontSize(12)
            .fontWeight(600)
            .fontColor(SUCCESS)
        }
      }
      .width('100%')

      GridRow({ columns: 2, gutter: { x: 10, y: 10 } }) {
        GridCol({ span: 1 }) {
          this.SummaryItem('当前模式', this.inputModeName(this.inputMode))
        }
        GridCol({ span: 1 }) {
          this.SummaryItem('中文字形',
            this.chineseVariant === ChineseVariant.SIMPLIFIED ? '简体中文' : '繁体中文')
        }
        GridCol({ span: 1 }) {
          this.SummaryItem('主题', findTheme(this.themeId).name)
        }
        GridCol({ span: 1 }) {
          this.SummaryItem('键盘高度', this.heightText())
        }
      }
      .width('100%')

      Flex({ wrap: FlexWrap.Wrap }) {
        Text('4 种输入方式')
          .fontSize(12)
          .fontColor(ACCENT)
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .margin({ right: 7, bottom: 7 })
          .backgroundColor(ACCENT_SOFT)
          .borderRadius(12)
        Text('10 套主题')
          .fontSize(12)
          .fontColor(ACCENT)
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .margin({ right: 7, bottom: 7 })
          .backgroundColor(ACCENT_SOFT)
          .borderRadius(12)
        Text('本地词库')
          .fontSize(12)
          .fontColor(SUCCESS)
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .margin({ right: 7, bottom: 7 })
          .backgroundColor('#EAF8F2')
          .borderRadius(12)
        Text('无需联网')
          .fontSize(12)
          .fontColor(SUCCESS)
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .margin({ bottom: 7 })
          .backgroundColor('#EAF8F2')
          .borderRadius(12)
      }
      .width('100%')
    }
    .width('100%')
    .padding(18)
    .backgroundColor(CARD_BACKGROUND)
    .borderRadius(20)
    .border({ width: 1, color: BORDER })
    .shadow({ radius: 16, color: '#0A1B2B4A', offsetX: 0, offsetY: 5 })
  }

  @Builder
  private InputModeOption(mode: InputMode) {
    Column({ space: 5 }) {
      Row() {
        Text(this.inputModeName(mode))
          .fontSize(15)
          .fontWeight(600)
          .fontColor(this.inputMode === mode ? ACCENT : TEXT_PRIMARY)
          .layoutWeight(1)
        if (this.inputMode === mode) {
          Text('✓')
            .fontSize(15)
            .fontWeight(700)
            .fontColor(ACCENT)
        }
      }
      .width('100%')
      Text(this.inputModeDescription(mode))
        .fontSize(12)
        .fontColor(TEXT_SECONDARY)
    }
    .width('100%')
    .height(78)
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Center)
    .padding(12)
    .backgroundColor(this.inputMode === mode ? ACCENT_SOFT : SURFACE_MUTED)
    .borderRadius(14)
    .border({ width: 1, color: this.inputMode === mode ? ACCENT : BORDER })
    .onClick(() => {
      this.selectInputMode(mode);
    })
  }

  @Builder
  private InputModeCard() {
    Column({ space: 15 }) {
      this.SectionHeader('输入方式', '选择键盘首次打开时使用的布局')
      GridRow({ columns: 2, gutter: { x: 10, y: 10 } }) {
        ForEach(this.inputModes, (mode: InputMode) => {
          GridCol({ span: 1 }) {
            this.InputModeOption(mode)
          }
        }, (mode: InputMode) => mode.toString())
      }
      .width('100%')
    }
    .width('100%')
    .padding(18)
    .backgroundColor(CARD_BACKGROUND)
    .borderRadius(20)
    .border({ width: 1, color: BORDER })
  }

  @Builder
  private VariantOption(title: string, value: ChineseVariant) {
    Row() {
      Text(title)
        .fontSize(14)
        .fontWeight(600)
        .fontColor(this.chineseVariant === value ? ACCENT : TEXT_PRIMARY)
        .layoutWeight(1)
      if (this.chineseVariant === value) {
        Text('✓')
          .fontSize(14)
          .fontWeight(700)
          .fontColor(ACCENT)
      }
    }
    .height(48)
    .padding({ left: 13, right: 13 })
    .backgroundColor(this.chineseVariant === value ? ACCENT_SOFT : SURFACE_MUTED)
    .borderRadius(13)
    .border({ width: 1, color: this.chineseVariant === value ? ACCENT : BORDER })
    .onClick(() => {
      this.selectChineseVariant(value);
    })
  }

  @Builder
  private LanguageCard() {
    Column({ space: 15 }) {
      this.SectionHeader('中文与拼音', '字形转换与拼音容错偏好')

      GridRow({ columns: 2, gutter: 10 }) {
        GridCol({ span: 1 }) {
          this.VariantOption('简体中文', ChineseVariant.SIMPLIFIED)
        }
        GridCol({ span: 1 }) {
          this.VariantOption('繁体中文', ChineseVariant.TRADITIONAL)
        }
      }
      .width('100%')

      Row({ space: 12 }) {
        Column({ space: 4 }) {
          Text('模糊拼音')
            .fontSize(15)
            .fontWeight(600)
            .fontColor(TEXT_PRIMARY)
          Text('自动兼容常见声母、韵母混淆，仅在拼音模式生效')
            .fontSize(12)
            .fontColor(TEXT_SECONDARY)
            .lineHeight(18)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.fuzzyPinyin })
          .selectedColor(ACCENT)
          .onChange((value: boolean) => {
            this.updateFuzzyPinyin(value);
          })
      }
      .width('100%')
      .padding({ top: 12, bottom: 2 })
    }
    .width('100%')
    .padding(18)
    .backgroundColor(CARD_BACKGROUND)
    .borderRadius(20)
    .border({ width: 1, color: BORDER })
  }

  @Builder
  private ThemeOption(theme: ThemeDefinition) {
    Column({ space: 9 }) {
      Row({ space: 5 }) {
        Column()
          .width(22)
          .height(28)
          .backgroundColor(theme.background)
          .borderRadius(7)
          .border({ width: 1, color: '#19000000' })
        Column()
          .width(22)
          .height(28)
          .backgroundColor(theme.keyBackground)
          .borderRadius(7)
          .border({ width: 1, color: '#19000000' })
        Column()
          .width(22)
          .height(28)
          .backgroundColor(theme.accent)
          .borderRadius(7)
      }

      Row() {
        Text(theme.name)
          .fontSize(13)
          .fontWeight(600)
          .fontColor(TEXT_PRIMARY)
          .layoutWeight(1)
          .maxLines(1)
        if (this.themeId === theme.id) {
          Text('✓')
            .fontSize(13)
            .fontWeight(700)
            .fontColor(theme.accent)
        }
      }
      .width('100%')
    }
    .width('100%')
    .height(84)
    .justifyContent(FlexAlign.Center)
    .padding({ left: 10, right: 10 })
    .backgroundColor(this.themeId === theme.id ? ACCENT_SOFT : SURFACE_MUTED)
    .borderRadius(14)
    .border({ width: this.themeId === theme.id ? 2 : 1, color: this.themeId === theme.id ? theme.accent : BORDER })
    .onClick(() => {
      this.selectTheme(theme.id);
    })
  }

  @Builder
  private ThemeCard() {
    Column({ space: 15 }) {
      this.SectionHeader('键盘主题', '10 套主题即时生效，深色主题也会同步到键盘')
      GridRow({
        columns: { xs: 2, sm: 2, md: 5, lg: 5 },
        gutter: { x: 10, y: 10 }
      }) {
        ForEach(THEMES, (theme: ThemeDefinition) => {
          GridCol({ span: 1 }) {
            this.ThemeOption(theme)
          }
        }, (theme: ThemeDefinition) => theme.id)
      }
      .width('100%')
    }
    .width('100%')
    .padding(18)
    .backgroundColor(CARD_BACKGROUND)
    .borderRadius(20)
    .border({ width: 1, color: BORDER })
  }

  @Builder
  private ValueLabel(value: string) {
    Text(value)
      .fontSize(12)
      .fontWeight(700)
      .fontColor(ACCENT)
      .padding({ left: 9, right: 9, top: 5, bottom: 5 })
      .backgroundColor(ACCENT_SOFT)
      .borderRadius(12)
  }

  @Builder
  private KeyboardCard() {
    Column({ space: 18 }) {
      this.SectionHeader('键盘与候选词', '调整键盘占屏比例和候选词阅读尺寸')

      Column({ space: 9 }) {
        Row() {
          Text('键盘高度')
            .fontSize(15)
            .fontWeight(600)
            .fontColor(TEXT_PRIMARY)
            .layoutWeight(1)
          this.ValueLabel(this.heightText())
        }
        .width('100%')
        Slider({ value: this.keyboardHeightRatio * 100, min: 30, max: 50, step: 1 })
          .width('100%')
          .selectedColor(ACCENT)
          .trackColor('#DDE4EF')
          .blockColor(ACCENT)
          .onChange((value: number, mode: SliderChangeMode) => {
            this.updateKeyboardHeight(value, mode);
          })
        Row() {
          Text('30%').fontSize(11).fontColor(TEXT_SECONDARY)
          Blank()
          Text('50%').fontSize(11).fontColor(TEXT_SECONDARY)
        }
        .width('100%')
      }

      Column({ space: 9 }) {
        Row() {
          Text('候选词字号')
            .fontSize(15)
            .fontWeight(600)
            .fontColor(TEXT_PRIMARY)
            .layoutWeight(1)
          this.ValueLabel(`${this.candidateFontSize} fp`)
        }
        .width('100%')
        Slider({ value: this.candidateFontSize, min: 16, max: 28, step: 1 })
          .width('100%')
          .selectedColor(ACCENT)
          .trackColor('#DDE4EF')
          .blockColor(ACCENT)
          .onChange((value: number, mode: SliderChangeMode) => {
            this.updateCandidateFontSize(value, mode);
          })
        Row() {
          Text('16').fontSize(11).fontColor(TEXT_SECONDARY)
          Blank()
          Text('28').fontSize(11).fontColor(TEXT_SECONDARY)
        }
        .width('100%')
      }

      Column({ space: 7 }) {
        Text('候选词预览')
          .fontSize(11)
          .fontColor(TEXT_SECONDARY)
        Text('你好   您好   你们   拟好')
          .fontSize(this.candidateFontSize)
          .fontColor(TEXT_PRIMARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(12)
      .backgroundColor(SURFACE_MUTED)
      .borderRadius(14)
    }
    .width('100%')
    .padding(18)
    .backgroundColor(CARD_BACKGROUND)
    .borderRadius(20)
    .border({ width: 1, color: BORDER })
  }

  @Builder
  private SwitchRow(title: string, description: string, enabled: boolean, change: (value: boolean) => void) {
    Row({ space: 12 }) {
      Column({ space: 4 }) {
        Text(title)
          .fontSize(15)
          .fontWeight(600)
          .fontColor(TEXT_PRIMARY)
        Text(description)
          .fontSize(12)
          .fontColor(TEXT_SECONDARY)
          .lineHeight(18)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: enabled })
        .selectedColor(ACCENT)
        .onChange(change)
    }
    .width('100%')
  }

  @Builder
  private FeedbackCard() {
    Column({ space: 18 }) {
      this.SectionHeader('声音与触感', '为每次按键选择合适的反馈')

      this.SwitchRow('按键声音', '轻触按键时播放提示音', this.soundEnabled, (value: boolean) => {
        this.updateSound(value);
      })

      Divider().color(BORDER)

      this.SwitchRow('触感反馈', '轻触按键时提供振动反馈', this.vibrationEnabled, (value: boolean) => {
        this.updateVibration(value);
      })

      Column({ space: 9 }) {
        Row() {
          Text('振动强度')
            .fontSize(14)
            .fontWeight(600)
            .fontColor(this.vibrationEnabled ? TEXT_PRIMARY : '#AAB2C0')
            .layoutWeight(1)
          this.ValueLabel(`${this.vibrationStrength}%`)
        }
        .width('100%')
        Slider({ value: this.vibrationStrength, min: 10, max: 100, step: 5 })
          .width('100%')
          .selectedColor(ACCENT)
          .trackColor('#DDE4EF')
          .blockColor(ACCENT)
          .enabled(this.vibrationEnabled)
          .opacity(this.vibrationEnabled ? 1 : 0.45)
          .onChange((value: number, mode: SliderChangeMode) => {
            this.updateVibrationStrength(value, mode);
          })
      }
      .width('100%')
      .padding(12)
      .backgroundColor(SURFACE_MUTED)
      .borderRadius(14)
    }
    .width('100%')
    .padding(18)
    .backgroundColor(CARD_BACKGROUND)
    .borderRadius(20)
    .border({ width: 1, color: BORDER })
  }

  @Builder
  private UserLexiconCard() {
    Column({ space: 16 }) {
      this.SectionHeader('个人词库', '自定义词优先显示，数据仅保存在应用沙箱内')

      Row({ space: 8 }) {
        TextInput({ placeholder: '拼音，如 openharmony', text: this.customPinyin })
          .fontSize(14)
          .height(42)
          .layoutWeight(1)
          .backgroundColor(SURFACE_MUTED)
          .onChange((value: string) => {
            this.customPinyin = value;
          })
        TextInput({ placeholder: '词语', text: this.customWord })
          .fontSize(14)
          .height(42)
          .layoutWeight(1)
          .backgroundColor(SURFACE_MUTED)
          .onChange((value: string) => {
            this.customWord = value;
          })
        Button('添加')
          .height(42)
          .fontSize(14)
          .backgroundColor(ACCENT)
          .onClick(() => this.addUserLexiconEntry())
      }
      .width('100%')

      if (this.lexiconMessage.length > 0) {
        Text(this.lexiconMessage)
          .fontSize(12)
          .fontColor(this.lexiconMessage === '已加入个人词库' || this.lexiconMessage === '已删除' ? SUCCESS : '#C53B3B')
      }

      if (this.userLexicon.length === 0) {
        Text('暂无自定义词；添加后会参与全拼候选排序。')
          .fontSize(13)
          .fontColor(TEXT_SECONDARY)
          .padding({ top: 4, bottom: 4 })
      } else {
        Column({ space: 6 }) {
          ForEach(this.userLexicon.slice(0, 12), (entry: UserLexiconEntry) => {
            Row({ space: 10 }) {
              Text(entry.code)
                .fontSize(13)
                .fontColor(ACCENT)
                .width('28%')
              Text(entry.word)
                .fontSize(15)
                .fontColor(TEXT_PRIMARY)
                .layoutWeight(1)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(`频次 ${entry.frequency}`)
                .fontSize(12)
                .fontColor(TEXT_SECONDARY)
              Text('删除')
                .fontSize(13)
                .fontColor('#C53B3B')
                .padding(6)
                .onClick(() => this.removeUserLexiconEntry(entry))
            }
            .width('100%')
            .padding({ left: 10, right: 8, top: 7, bottom: 7 })
            .backgroundColor(SURFACE_MUTED)
            .borderRadius(10)
          }, (entry: UserLexiconEntry) => `${entry.code}-${entry.word}`)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(18)
    .backgroundColor(CARD_BACKGROUND)
    .borderRadius(20)
    .border({ width: 1, color: BORDER })
  }

  @Builder
  private PrivacyCard() {
    Row({ space: 14 }) {
      Column() {
        Text('盾')
          .fontSize(14)
          .fontWeight(700)
          .fontColor(SUCCESS)
      }
      .width(38)
      .height(38)
      .justifyContent(FlexAlign.Center)
      .backgroundColor('#EAF8F2')
      .borderRadius(13)

      Column({ space: 5 }) {
        Text('隐私说明')
          .fontSize(16)
          .fontWeight(700)
          .fontColor(TEXT_PRIMARY)
        Text('输入偏好、剪贴板内容和个性词频仅保存在设备本地。本应用不申请联网权限，也不会上传输入内容；清除应用数据会重置这些设置。')
          .fontSize(13)
          .fontColor(TEXT_SECONDARY)
          .lineHeight(20)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding(18)
    .backgroundColor('#F1FBF7')
    .borderRadius(20)
    .border({ width: 1, color: '#CFEDE1' })
  }

  build() {
    Scroll() {
      Row() {
        Column({ space: 18 }) {
          this.PageHeader()

          GridRow({
            columns: { xs: 1, sm: 1, md: 2, lg: 2 },
            gutter: { x: 16, y: 16 }
          }) {
            GridCol({ span: 1 }) {
              this.ActivationCard()
            }
            GridCol({ span: 1 }) {
              this.StatusCard()
            }
            GridCol({ span: 1 }) {
              this.InputModeCard()
            }
            GridCol({ span: 1 }) {
              this.LanguageCard()
            }
            GridCol({ span: { xs: 1, sm: 1, md: 2, lg: 2 } }) {
              this.ThemeCard()
            }
            GridCol({ span: 1 }) {
              this.KeyboardCard()
            }
            GridCol({ span: 1 }) {
              this.FeedbackCard()
            }
            GridCol({ span: { xs: 1, sm: 1, md: 2, lg: 2 } }) {
              this.UserLexiconCard()
            }
            GridCol({ span: { xs: 1, sm: 1, md: 2, lg: 2 } }) {
              this.PrivacyCard()
            }
          }
          .width('100%')

          Text('OpenHarmony 输入法 · 所有更改实时保存')
            .fontSize(12)
            .fontColor('#98A2B3')
            .padding({ top: 4, bottom: 18 })
        }
        .width('100%')
        .constraintSize({ maxWidth: 1120 })
        .padding({ left: 20, right: 20, top: 18 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BACKGROUND)
    .scrollBar(BarState.Auto)
    .edgeEffect(EdgeEffect.Spring)
  }
}
