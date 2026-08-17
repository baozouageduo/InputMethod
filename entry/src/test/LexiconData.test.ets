import { describe, it, expect } from '@ohos/hypium';
import {
  ASSOCIATION_ENTRIES,
  ENGLISH_WORDS,
  PHRASE_ENTRIES,
  PINYIN_CHAR_ENTRIES,
  STROKE_ENTRIES
} from '../main/ets/data/LexiconData';

function charactersForCode(code: string): string {
  for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length; index++) {
    if (PINYIN_CHAR_ENTRIES[index].code === code) {
      return PINYIN_CHAR_ENTRIES[index].chars;
    }
  }
  return '';
}

export default function lexiconDataTest() {
  describe('LexiconData', () => {
    it('hasExpectedDatasetCounts', 0, () => {
      expect(PINYIN_CHAR_ENTRIES.length).assertEqual(413);
      expect(PHRASE_ENTRIES.length).assertEqual(363);
      expect(ASSOCIATION_ENTRIES.length).assertEqual(12);
      expect(STROKE_ENTRIES.length).assertEqual(26);
      expect(ENGLISH_WORDS.length).assertEqual(191);
    });

    it('coversAllGb2312HanCharacters', 0, () => {
      const codes: Set<string> = new Set<string>();
      const uniqueCharacters: Set<string> = new Set<string>();
      let totalListedCharacters: number = 0;
      let valid: boolean = true;

      for (let entryIndex: number = 0; entryIndex < PINYIN_CHAR_ENTRIES.length; entryIndex++) {
        const code: string = PINYIN_CHAR_ENTRIES[entryIndex].code;
        const characters: string = PINYIN_CHAR_ENTRIES[entryIndex].chars;
        if (!/^[a-z]+$/.test(code) || characters.length === 0 || codes.has(code)) {
          valid = false;
        }
        codes.add(code);
        for (let charIndex: number = 0; charIndex < characters.length; charIndex++) {
          uniqueCharacters.add(characters.charAt(charIndex));
          totalListedCharacters++;
        }
      }

      expect(valid).assertTrue();
      expect(uniqueCharacters.size).assertEqual(6763);
      expect(totalListedCharacters >= 6763).assertTrue();
    });

    it('containsRepresentativeGb2312Candidates', 0, () => {
      expect(charactersForCode('a').indexOf('\u554a') >= 0).assertTrue();
      expect(charactersForCode('han').indexOf('\u6c49') >= 0).assertTrue();
      expect(charactersForCode('yu').indexOf('\u8bed') >= 0).assertTrue();
      expect(charactersForCode('zhong').indexOf('\u4e2d') >= 0).assertTrue();

      // Representative level-2 GB2312 characters guard against accidentally
      // shipping only the common level-1 subset.
      expect(charactersForCode('chu').indexOf('\u4e8d') >= 0).assertTrue();
      expect(charactersForCode('ji').indexOf('\u4e0c') >= 0).assertTrue();
      expect(charactersForCode('yue').indexOf('\u9fa0') >= 0).assertTrue();
    });

    it('containsUsableAuxiliaryDatasets', 0, () => {
      let valid: boolean = true;
      for (let index: number = 0; index < PHRASE_ENTRIES.length; index++) {
        if (PHRASE_ENTRIES[index].code.length === 0 || PHRASE_ENTRIES[index].words.length === 0) {
          valid = false;
        }
      }
      for (let index: number = 0; index < ASSOCIATION_ENTRIES.length; index++) {
        if (ASSOCIATION_ENTRIES[index].text.length === 0 || ASSOCIATION_ENTRIES[index].next.length === 0) {
          valid = false;
        }
      }
      for (let index: number = 0; index < STROKE_ENTRIES.length; index++) {
        if (STROKE_ENTRIES[index].code.length === 0 || STROKE_ENTRIES[index].chars.length === 0) {
          valid = false;
        }
      }
      for (let index: number = 0; index < ENGLISH_WORDS.length; index++) {
        if (ENGLISH_WORDS[index].length === 0) {
          valid = false;
        }
      }
      expect(valid).assertTrue();
    });
  });
}
