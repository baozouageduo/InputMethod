import type Want from '@ohos.app.ability.Want';
import InputMethodExtensionAbility from '@ohos.InputMethodExtensionAbility';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { ImeController } from './ImeController';
import { SettingsStore } from '../model/SettingsStore';
import { KeySoundManager } from '../model/KeySoundManager';

const DOMAIN: number = 0x0000;
const TAG: string = 'ImeExtensionAbility';

export default class ImeExtensionAbility extends InputMethodExtensionAbility {
  private imeController: ImeController | undefined = undefined;

  onCreate(_want: Want): void {
    hilog.info(DOMAIN, TAG, 'Input method extension created');
    KeySoundManager.getInstance().initialize(this.context.resourceManager);
    this.imeController = new ImeController(this.context);
    // Framework events are not replayed. Register synchronously so the first
    // inputStart cannot be lost while Preferences is being opened.
    this.imeController.start();
    SettingsStore.getInstance().initialize(this.context).catch(() => {
      hilog.warn(DOMAIN, TAG, 'Settings initialization failed; using in-memory defaults');
    });
  }

  onDestroy(): void {
    KeySoundManager.getInstance().release();
    const controller = this.imeController;
    this.imeController = undefined;
    if (controller !== undefined) {
      controller.destroy();
    }
    hilog.info(DOMAIN, TAG, 'Input method extension destroyed');
  }
}
