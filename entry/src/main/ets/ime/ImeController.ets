import type { BusinessError } from '@ohos.base';
import display from '@ohos.display';
import inputMethodEngine from '@ohos.inputMethodEngine';
import type InputMethodExtensionContext from '@ohos.InputMethodExtensionContext';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { InputClientService } from './InputClientService';

const DOMAIN: number = 0x0000;
const TAG: string = 'ImeController';
const KEYBOARD_PAGE: string = 'pages/Keyboard';
const DEFAULT_HEIGHT_RATIO: number = 0.40;
const MIN_HEIGHT_RATIO: number = 0.30;
const MAX_HEIGHT_RATIO: number = 0.50;

/** Owns the IME framework listeners and the fixed soft-keyboard panel. */
export class ImeController {
  private readonly context: InputMethodExtensionContext;
  private readonly inputMethodAbility: inputMethodEngine.InputMethodAbility;
  private readonly inputClientService: InputClientService;

  private panel: inputMethodEngine.Panel | undefined = undefined;
  private started: boolean = false;
  private destroyed: boolean = false;
  private displayListenerRegistered: boolean = false;

  private readonly inputStartListener = (
    keyboardController: inputMethodEngine.KeyboardController,
    inputClient: inputMethodEngine.InputClient
  ): void => {
    this.inputClientService.onInputStart(keyboardController, inputClient);
    this.showPanel();
  };

  private readonly inputStopListener = (): void => {
    this.inputClientService.onInputStop();
    this.hidePanel();
  };

  private readonly displayChangeListener = (_displayId: number): void => {
    this.resizePanel();
  };

  public constructor(context: InputMethodExtensionContext) {
    this.context = context;
    this.inputMethodAbility = inputMethodEngine.getInputMethodAbility();
    this.inputClientService = InputClientService.getInstance();
  }

  public start(): void {
    if (this.started || this.destroyed) {
      return;
    }
    this.started = true;
    this.inputMethodAbility.on('inputStart', this.inputStartListener);
    this.inputMethodAbility.on('inputStop', this.inputStopListener);

    try {
      display.on('change', this.displayChangeListener);
      this.displayListenerRegistered = true;
    } catch (error) {
      this.logFailure('registerDisplayListener', error as BusinessError);
    }

    this.createPanel().catch((error: BusinessError) => {
      this.logFailure('createPanel', error);
    });
  }

  public destroy(): void {
    if (this.destroyed) {
      return;
    }
    this.destroyed = true;
    this.inputClientService.onInputStop();

    if (this.started) {
      try {
        this.inputMethodAbility.off('inputStart', this.inputStartListener);
      } catch (error) {
        this.logFailure('unregisterInputStartListener', error as BusinessError);
      }
      try {
        this.inputMethodAbility.off('inputStop', this.inputStopListener);
      } catch (error) {
        this.logFailure('unregisterInputStopListener', error as BusinessError);
      }
      this.started = false;
    }

    if (this.displayListenerRegistered) {
      try {
        display.off('change', this.displayChangeListener);
      } catch (error) {
        this.logFailure('unregisterDisplayListener', error as BusinessError);
      }
      this.displayListenerRegistered = false;
    }

    const panel = this.panel;
    this.panel = undefined;
    if (panel !== undefined) {
      try {
        this.inputMethodAbility.destroyPanel(panel).catch((error: BusinessError) => {
          this.logFailure('destroyPanel', error);
        });
      } catch (error) {
        this.logFailure('destroyPanel', error as BusinessError);
      }
    }
  }

  /** Re-reads keyboardHeightRatio so a settings UI can request a live resize. */
  public resizePanel(): void {
    const panel = this.panel;
    if (panel === undefined || this.destroyed) {
      return;
    }
    this.applyPanelSize(panel).catch((error: BusinessError) => {
      this.logFailure('resizePanel', error);
    });
  }

  private async createPanel(): Promise<void> {
    try {
      const panelInfo: inputMethodEngine.PanelInfo = {
        type: inputMethodEngine.PanelType.SOFT_KEYBOARD,
        flag: inputMethodEngine.PanelFlag.FLG_FIXED
      };
      const panel: inputMethodEngine.Panel = await this.inputMethodAbility.createPanel(this.context, panelInfo);

      if (this.destroyed) {
        await this.inputMethodAbility.destroyPanel(panel);
        return;
      }

      this.panel = panel;
      await this.applyPanelSize(panel);
      if (this.destroyed || this.panel !== panel) {
        return;
      }
      await panel.setUiContent(KEYBOARD_PAGE);
      if (this.inputClientService.isActive()) {
        await panel.show();
      }
      hilog.info(DOMAIN, TAG, 'Keyboard panel is ready');
    } catch (error) {
      this.logFailure('createPanel', error as BusinessError);
    }
  }

  private async applyPanelSize(panel: inputMethodEngine.Panel): Promise<void> {
    let currentDisplay: display.Display;
    try {
      currentDisplay = display.getDefaultDisplaySync();
    } catch (error) {
      this.logFailure('getDefaultDisplay', error as BusinessError);
      return;
    }
    const ratio: number = this.getKeyboardHeightRatio();
    const panelHeight: number = Math.max(1, Math.round(currentDisplay.height * ratio));

    AppStorage.setOrCreate<boolean>('isLandscape', currentDisplay.width > currentDisplay.height);
    AppStorage.setOrCreate<number>('keyboardPanelHeight', panelHeight);
    AppStorage.setOrCreate<number>('keyboardPanelWidth', currentDisplay.width);
    await panel.resize(currentDisplay.width, panelHeight);
    await panel.moveTo(0, currentDisplay.height - panelHeight);
  }

  private getKeyboardHeightRatio(): number {
    let ratio: number | undefined = AppStorage.get<number>('keyboardHeightRatio');
    if (ratio === undefined || !Number.isFinite(ratio)) {
      ratio = DEFAULT_HEIGHT_RATIO;
    }
    ratio = Math.min(MAX_HEIGHT_RATIO, Math.max(MIN_HEIGHT_RATIO, ratio));
    AppStorage.setOrCreate<number>('keyboardHeightRatio', ratio);
    return ratio;
  }

  private showPanel(): void {
    const panel = this.panel;
    if (panel === undefined || this.destroyed) {
      return;
    }
    panel.show().catch((error: BusinessError) => {
      this.logFailure('showPanel', error);
    });
  }

  private hidePanel(): void {
    const panel = this.panel;
    if (panel === undefined || this.destroyed) {
      return;
    }
    panel.hide().catch((error: BusinessError) => {
      this.logFailure('hidePanel', error);
    });
  }

  private logFailure(action: string, error: BusinessError): void {
    hilog.error(DOMAIN, TAG, '%{public}s failed, code=%{public}d', action, error.code);
  }
}

export default ImeController;
