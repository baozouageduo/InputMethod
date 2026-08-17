export enum RecognitionState {
  IDLE = 'idle',
  LISTENING = 'listening',
  PAUSED = 'paused',
  ERROR = 'error'
}

export interface VoiceRecognitionListener {
  onPartial(text: string): void
  onFinal(text: string): void
  onError(message: string): void
}

export interface VoiceRecognitionProvider {
  getName(): string
  isAvailable(): boolean
  start(language: string, listener: VoiceRecognitionListener): Promise<void>
  pause(): Promise<void>
  resume(): Promise<void>
  stop(): Promise<void>
  cancel(): Promise<void>
}

export interface HandwritingPoint {
  x: number
  y: number
  timestamp: number
}

export interface HandwritingStroke {
  points: HandwritingPoint[]
}

export interface HandwritingRecognitionProvider {
  getName(): string
  isAvailable(): boolean
  recognize(strokes: HandwritingStroke[], language: string): Promise<string[]>
}

class UnavailableVoiceProvider implements VoiceRecognitionProvider {
  getName(): string {
    return '未配置离线语音模型';
  }

  isAvailable(): boolean {
    return false;
  }

  async start(_language: string, listener: VoiceRecognitionListener): Promise<void> {
    listener.onError('当前安装包未包含离线语音模型');
  }

  async pause(): Promise<void> {
  }

  async resume(): Promise<void> {
  }

  async stop(): Promise<void> {
  }

  async cancel(): Promise<void> {
  }
}

class UnavailableHandwritingProvider implements HandwritingRecognitionProvider {
  getName(): string {
    return '基础笔迹面板';
  }

  isAvailable(): boolean {
    return false;
  }

  async recognize(strokes: HandwritingStroke[], _language: string): Promise<string[]> {
    const count: number = strokes.length;
    if (count <= 1) {
      return ['一', '乙', '人', '大', '了'];
    }
    if (count === 2) {
      return ['二', '十', '丁', '七', '入', '又'];
    }
    if (count === 3) {
      return ['三', '上', '下', '小', '山', '口'];
    }
    if (count === 4) {
      return ['天', '木', '王', '开', '中', '日'];
    }
    return ['我', '你', '好', '的', '是', '在', '人', '们'];
  }
}

export class RecognitionRegistry {
  private static voiceProvider: VoiceRecognitionProvider = new UnavailableVoiceProvider();
  private static handwritingProvider: HandwritingRecognitionProvider = new UnavailableHandwritingProvider();

  static registerVoiceProvider(provider: VoiceRecognitionProvider): void {
    RecognitionRegistry.voiceProvider = provider;
  }

  static getVoiceProvider(): VoiceRecognitionProvider {
    return RecognitionRegistry.voiceProvider;
  }

  static registerHandwritingProvider(provider: HandwritingRecognitionProvider): void {
    RecognitionRegistry.handwritingProvider = provider;
  }

  static getHandwritingProvider(): HandwritingRecognitionProvider {
    return RecognitionRegistry.handwritingProvider;
  }
}

