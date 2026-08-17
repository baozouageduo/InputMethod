import { vibrator } from '@kit.SensorServiceKit';

export class HapticFeedback {
  static tap(enabled: boolean, strength: number): void {
    if (!enabled) {
      return;
    }
    const duration: number = Math.max(8, Math.min(35, Math.round(strength / 4)));
    try {
      vibrator.startVibration({ type: 'time', duration: duration }, { usage: 'touch' }).catch(() => {
        // Some devices do not have a vibrator. Input must still succeed.
      });
    } catch (_) {
      // Permission or capability failures must never block text input.
    }
  }
}
