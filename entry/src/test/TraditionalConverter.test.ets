import { describe, it, expect } from '@ohos/hypium';
import { TRADITIONAL_PAIRS } from '../main/ets/data/TraditionalData';
import { TraditionalConverter } from '../main/ets/model/TraditionalConverter';

export default function traditionalConverterTest() {
  describe('TraditionalConverter', () => {
    const converter: TraditionalConverter = TraditionalConverter.getInstance();

    it('convertsInputMethodPhrase', 0, () => {
      expect(converter.toTraditional('\u6c49\u8bed\u8f93\u5165\u6cd5'))
        .assertEqual('\u6f22\u8a9e\u8f38\u5165\u6cd5');
    });

    it('preservesUnmappedContent', 0, () => {
      expect(converter.toTraditional('OpenHarmony 123, OK!')).assertEqual('OpenHarmony 123, OK!');
      expect(converter.toTraditional('\u6f22\u8a9e\u8f38\u5165\u6cd5')).assertEqual('\u6f22\u8a9e\u8f38\u5165\u6cd5');
      expect(converter.toTraditional('')).assertEqual('');
    });

    it('loadsCompleteTraditionalMapping', 0, () => {
      expect(TRADITIONAL_PAIRS.length >= 2000).assertTrue();
      expect(converter.toTraditional('\u7231\u56fd\u8bbe\u7f6e\u8bcd\u5e93'))
        .assertEqual('\u611b\u570b\u8a2d\u7f6e\u8a5e\u5eab');
    });
  });
}
