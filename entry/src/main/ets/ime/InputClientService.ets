import type { BusinessError } from '@ohos.base';
import inputMethodEngine from '@ohos.inputMethodEngine';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN: number = 0x0000;
const TAG: string = 'InputClientService';
const DEFAULT_INPUT_PATTERN: number = 0;
const SESSION_GENERATION_KEY: string = 'imeSessionGeneration';
const ACTIVE_KEY: string = 'imeActive';
const INPUT_PATTERN_KEY: string = 'imeInputPattern';

/**
 * Process-wide bridge between the keyboard UI and the editor currently bound
 * to this input method. No entered, selected, or surrounding text is logged.
 */
export class InputClientService {
  private static instance: InputClientService | undefined = undefined;

  private keyboardController: inputMethodEngine.KeyboardController | undefined = undefined;
  private inputClient: inputMethodEngine.InputClient | undefined = undefined;
  private enterKeyType: number | undefined = undefined;
  private sessionGeneration: number = 0;
  private imeActive: boolean = false;
  private inputPattern: number = DEFAULT_INPUT_PATTERN;

  private constructor() {
    this.publishSessionState();
  }

  public static getInstance(): InputClientService {
    if (InputClientService.instance === undefined) {
      InputClientService.instance = new InputClientService();
    }
    return InputClientService.instance;
  }

  public onInputStart(
    keyboardController: inputMethodEngine.KeyboardController,
    inputClient: inputMethodEngine.InputClient
  ): void {
    this.keyboardController = keyboardController;
    this.inputClient = inputClient;
    this.enterKeyType = undefined;
    this.sessionGeneration += 1;
    this.imeActive = true;
    this.inputPattern = DEFAULT_INPUT_PATTERN;
    this.publishSessionState();
    this.refreshEditorAttributes(inputClient);
  }

  public onInputStop(): void {
    this.keyboardController = undefined;
    this.inputClient = undefined;
    this.enterKeyType = undefined;
    this.sessionGeneration += 1;
    this.imeActive = false;
    this.inputPattern = DEFAULT_INPUT_PATTERN;
    this.publishSessionState();
  }

  public isActive(): boolean {
    return this.inputClient !== undefined && this.keyboardController !== undefined;
  }

  public getInputPattern(): number {
    return this.inputPattern;
  }

  public async insert(text: string): Promise<boolean> {
    const inputClient = this.inputClient;
    if (inputClient === undefined || text.length === 0) {
      return false;
    }
    try {
      return await inputClient.insertText(text);
    } catch (error) {
      this.logFailure('insert', error as BusinessError);
      return false;
    }
  }

  public insertText(text: string): Promise<boolean> {
    return this.insert(text);
  }

  /** Deletes characters before the caret (the visible Backspace action). */
  public async deleteBackward(length: number = 1): Promise<boolean> {
    const inputClient = this.inputClient;
    const safeLength: number = this.normalizeLength(length);
    if (inputClient === undefined || safeLength === 0) {
      return false;
    }
    try {
      // OpenHarmony names the API relative to the input direction. The
      // official Kika sample uses deleteForward for the Backspace key.
      return await inputClient.deleteForward(safeLength);
    } catch (error) {
      this.logFailure('deleteBackward', error as BusinessError);
      return false;
    }
  }

  /** Deletes characters after the caret (the visible Forward Delete action). */
  public async deleteForward(length: number = 1): Promise<boolean> {
    const inputClient = this.inputClient;
    const safeLength: number = this.normalizeLength(length);
    if (inputClient === undefined || safeLength === 0) {
      return false;
    }
    try {
      return await inputClient.deleteBackward(safeLength);
    } catch (error) {
      this.logFailure('deleteForward', error as BusinessError);
      return false;
    }
  }

  public async enter(): Promise<boolean> {
    const inputClient = this.inputClient;
    if (inputClient === undefined) {
      return false;
    }
    try {
      let action: number | undefined = this.enterKeyType;
      if (action === undefined) {
        const editorAttribute: inputMethodEngine.EditorAttribute = await inputClient.getEditorAttribute();
        if (this.inputClient !== inputClient) {
          return false;
        }
        action = editorAttribute.enterKeyType;
        this.storeEditorAttributes(editorAttribute);
      }
      return await inputClient.sendKeyFunction(action);
    } catch (error) {
      this.logFailure('enter', error as BusinessError);
      return false;
    }
  }

  public moveCursor(direction: inputMethodEngine.Direction): Promise<boolean> {
    return this.performCursorMove(direction);
  }

  public moveCursorUp(): Promise<boolean> {
    return this.performCursorMove(inputMethodEngine.Direction.CURSOR_UP);
  }

  public moveCursorDown(): Promise<boolean> {
    return this.performCursorMove(inputMethodEngine.Direction.CURSOR_DOWN);
  }

  public moveCursorLeft(): Promise<boolean> {
    return this.performCursorMove(inputMethodEngine.Direction.CURSOR_LEFT);
  }

  public moveCursorRight(): Promise<boolean> {
    return this.performCursorMove(inputMethodEngine.Direction.CURSOR_RIGHT);
  }

  public selectAll(): Promise<boolean> {
    return this.performExtendAction(inputMethodEngine.ExtendAction.SELECT_ALL, 'selectAll');
  }

  public copy(): Promise<boolean> {
    return this.performExtendAction(inputMethodEngine.ExtendAction.COPY, 'copy');
  }

  public cut(): Promise<boolean> {
    return this.performExtendAction(inputMethodEngine.ExtendAction.CUT, 'cut');
  }

  public paste(): Promise<boolean> {
    return this.performExtendAction(inputMethodEngine.ExtendAction.PASTE, 'paste');
  }

  public async hide(): Promise<boolean> {
    const keyboardController = this.keyboardController;
    if (keyboardController === undefined) {
      return false;
    }
    try {
      await keyboardController.hide();
      return true;
    } catch (error) {
      this.logFailure('hide', error as BusinessError);
      return false;
    }
  }

  public hideKeyboard(): Promise<boolean> {
    return this.hide();
  }

  private async performCursorMove(direction: inputMethodEngine.Direction): Promise<boolean> {
    const inputClient = this.inputClient;
    if (inputClient === undefined) {
      return false;
    }
    try {
      await inputClient.moveCursor(direction);
      return true;
    } catch (error) {
      this.logFailure('moveCursor', error as BusinessError);
      return false;
    }
  }

  private async performExtendAction(action: inputMethodEngine.ExtendAction, actionName: string): Promise<boolean> {
    const inputClient = this.inputClient;
    if (inputClient === undefined) {
      return false;
    }
    try {
      await inputClient.sendExtendAction(action);
      return true;
    } catch (error) {
      this.logFailure(actionName, error as BusinessError);
      return false;
    }
  }

  private refreshEditorAttributes(inputClient: inputMethodEngine.InputClient): void {
    inputClient.getEditorAttribute()
      .then((editorAttribute: inputMethodEngine.EditorAttribute) => {
        if (this.inputClient === inputClient) {
          this.storeEditorAttributes(editorAttribute);
        }
      })
      .catch((error: BusinessError) => {
        this.logFailure('getEditorAttribute', error);
      });
  }

  private storeEditorAttributes(editorAttribute: inputMethodEngine.EditorAttribute): void {
    this.enterKeyType = editorAttribute.enterKeyType;
    this.inputPattern = editorAttribute.inputPattern;
    AppStorage.setOrCreate<number>('enterKeyType', editorAttribute.enterKeyType);
    AppStorage.set<number>('enterKeyType', editorAttribute.enterKeyType);
    AppStorage.setOrCreate<number>('inputPattern', editorAttribute.inputPattern);
    AppStorage.set<number>('inputPattern', editorAttribute.inputPattern);
    AppStorage.setOrCreate<number>(INPUT_PATTERN_KEY, this.inputPattern);
    AppStorage.set<number>(INPUT_PATTERN_KEY, this.inputPattern);
  }

  private publishSessionState(): void {
    AppStorage.setOrCreate<number>(SESSION_GENERATION_KEY, this.sessionGeneration);
    AppStorage.set<number>(SESSION_GENERATION_KEY, this.sessionGeneration);
    AppStorage.setOrCreate<boolean>(ACTIVE_KEY, this.imeActive);
    AppStorage.set<boolean>(ACTIVE_KEY, this.imeActive);
    AppStorage.setOrCreate<number>(INPUT_PATTERN_KEY, this.inputPattern);
    AppStorage.set<number>(INPUT_PATTERN_KEY, this.inputPattern);
  }

  private normalizeLength(length: number): number {
    if (!Number.isFinite(length) || length <= 0) {
      return 0;
    }
    return Math.floor(length);
  }

  private logFailure(action: string, error: BusinessError): void {
    hilog.error(DOMAIN, TAG, '%{public}s failed, code=%{public}d', action, error.code);
  }
}

export default InputClientService;
