import { audio } from '@kit.AudioKit';
import { media } from '@kit.MediaKit';
import { resourceManager } from '@kit.LocalizationKit';

const SOUND_FILE: string = 'key_click.wav';

export class KeySoundManager {
  private static instance: KeySoundManager = new KeySoundManager();
  private soundPool: media.SoundPool | undefined = undefined;
  private soundId: number = 0;
  private initializing: boolean = false;

  static getInstance(): KeySoundManager {
    return KeySoundManager.instance;
  }

  private constructor() {
  }

  initialize(manager: resourceManager.ResourceManager): void {
    if (this.initializing || this.soundPool !== undefined) {
      return;
    }
    this.initializing = true;
    const rendererInfo: audio.AudioRendererInfo = {
      usage: audio.StreamUsage.STREAM_USAGE_UNKNOWN,
      rendererFlags: 0
    };
    media.createSoundPool(3, rendererInfo).then((pool: media.SoundPool) => {
      this.soundPool = pool;
      return manager.getRawFd(SOUND_FILE);
    }).then((descriptor: resourceManager.RawFileDescriptor) => {
      if (this.soundPool === undefined) {
        return 0;
      }
      return this.soundPool.load(descriptor.fd, descriptor.offset, descriptor.length);
    }).then((soundId: number) => {
      this.soundId = soundId;
      this.initializing = false;
      manager.closeRawFd(SOUND_FILE).catch(() => {
      });
    }).catch(() => {
      this.initializing = false;
    });
  }

  play(enabled: boolean): void {
    if (!enabled || this.soundPool === undefined || this.soundId <= 0) {
      return;
    }
    const parameters: media.PlayParameters = {
      loop: 0,
      leftVolume: 0.20,
      rightVolume: 0.20,
      priority: 1
    };
    try {
      this.soundPool.play(this.soundId, parameters).catch(() => {
      });
    } catch (_) {
      // Audio focus or device capability failures must not block input.
    }
  }

  release(): void {
    const pool: media.SoundPool | undefined = this.soundPool;
    this.soundPool = undefined;
    this.soundId = 0;
    if (pool !== undefined) {
      try {
        pool.release().catch(() => {
        });
      } catch (_) {
      }
    }
  }
}

