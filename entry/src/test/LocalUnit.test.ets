import { describe, it, expect } from '@ohos/hypium';
import { THEMES } from '../main/ets/data/ThemeData';
import { EMOJI_CATEGORIES, SYMBOL_GROUPS } from '../main/ets/data/EmojiData';

export default function localUnitTest() {
  describe('ImeResourceData', () => {
    it('containsConfiguredThemesAndEmojiResources', 0, () => {
      expect(THEMES.length).assertEqual(10);
      expect(THEMES[0].id.length > 0).assertTrue();
      expect(EMOJI_CATEGORIES.length >= 8).assertTrue();
      expect(EMOJI_CATEGORIES[0].items.length >= 20).assertTrue();
      expect(SYMBOL_GROUPS.length >= 4).assertTrue();
    });
  });
}
