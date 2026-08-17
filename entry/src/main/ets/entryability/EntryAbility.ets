import { abilityAccessCtrl, AbilityConstant, ConfigurationConstant, Permissions, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { SettingsStore } from '../model/SettingsStore';

const DOMAIN = 0x0000;
const TAG = 'ImeSettings';

export default class EntryAbility extends UIAbility {
  private settingsInitialization: Promise<void> | undefined = undefined;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Failed to set color mode. Cause: %{public}s', JSON.stringify(err));
    }
    this.settingsInitialization = SettingsStore.getInstance().initialize(this.context);
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageCreate');

    if (!this.settingsInitialization) {
      this.settingsInitialization = SettingsStore.getInstance().initialize(this.context);
    }

    this.settingsInitialization.then(() => {
      this.loadSettingsPage(windowStage);
    }).catch((error: Error) => {
      hilog.error(DOMAIN, TAG, 'Failed to initialize settings. Cause: %{public}s', error.message);
      this.loadSettingsPage(windowStage);
    });
  }

  private loadSettingsPage(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load settings page. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading the settings page.');
      this.requestClipboardPermission();
    });
  }

  private requestClipboardPermission(): void {
    const permissions: Permissions[] = ['ohos.permission.READ_PASTEBOARD'];
    try {
      abilityAccessCtrl.createAtManager().requestPermissionsFromUser(this.context, permissions).catch(() => {
        hilog.warn(DOMAIN, TAG, 'Clipboard permission was not granted');
      });
    } catch (_) {
      hilog.warn(DOMAIN, TAG, 'Clipboard permission request is unavailable');
    }
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onBackground');
  }
}
