import { describe, it, expect } from '@ohos/hypium';
import {
  HandwritingRecognitionProvider,
  HandwritingStroke,
  RecognitionRegistry,
  VoiceRecognitionListener,
  VoiceRecognitionProvider
} from '../main/ets/services/RecognitionProvider';

class CapturingVoiceListener implements VoiceRecognitionListener {
  errorMessage: string = '';

  onPartial(_text: string): void {
  }

  onFinal(_text: string): void {
  }

  onError(message: string): void {
    this.errorMessage = message;
  }
}

function createStrokes(count: number): HandwritingStroke[] {
  const strokes: HandwritingStroke[] = [];
  for (let index: number = 0; index < count; index++) {
    strokes.push({ points: [] });
  }
  return strokes;
}

export default function recognitionProviderTest() {
  describe('RecognitionProviderFallback', () => {
    it('reportsUnavailableVoiceModel', 0, async () => {
      const provider: VoiceRecognitionProvider = RecognitionRegistry.getVoiceProvider();
      const listener: CapturingVoiceListener = new CapturingVoiceListener();

      expect(provider.isAvailable()).assertFalse();
      expect(provider.getName().indexOf('\u672a\u914d\u7f6e') >= 0).assertTrue();
      await provider.start('zh-CN', listener);
      expect(listener.errorMessage).assertEqual('\u5f53\u524d\u5b89\u88c5\u5305\u672a\u5305\u542b\u79bb\u7ebf\u8bed\u97f3\u6a21\u578b');

      // Fallback lifecycle operations are deliberately safe no-ops.
      await provider.pause();
      await provider.resume();
      await provider.stop();
      await provider.cancel();
    });

    it('returnsDeterministicHandwritingFallbacks', 0, async () => {
      const provider: HandwritingRecognitionProvider = RecognitionRegistry.getHandwritingProvider();
      expect(provider.isAvailable()).assertFalse();

      const oneStroke: string[] = await provider.recognize(createStrokes(1), 'zh-CN');
      const twoStrokes: string[] = await provider.recognize(createStrokes(2), 'zh-CN');
      const threeStrokes: string[] = await provider.recognize(createStrokes(3), 'zh-CN');
      const fourStrokes: string[] = await provider.recognize(createStrokes(4), 'zh-CN');
      const manyStrokes: string[] = await provider.recognize(createStrokes(5), 'zh-CN');

      expect(oneStroke[0]).assertEqual('\u4e00');
      expect(twoStrokes[0]).assertEqual('\u4e8c');
      expect(threeStrokes[0]).assertEqual('\u4e09');
      expect(fourStrokes[0]).assertEqual('\u5929');
      expect(manyStrokes[0]).assertEqual('\u6211');
      expect(oneStroke.length >= 5).assertTrue();
      expect(manyStrokes.length >= 5).assertTrue();
    });
  });
}
