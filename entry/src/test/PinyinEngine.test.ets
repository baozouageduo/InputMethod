import { describe, it, expect } from '@ohos/hypium';
import PinyinEngine from '../main/ets/model/PinyinEngine';
import {
  ASSOCIATION_ENTRIES,
  ENGLISH_WORDS,
  PHRASE_ENTRIES,
  PINYIN_CHAR_ENTRIES,
  PinyinCharEntry,
  STROKE_ENTRIES
} from '../main/ets/data/LexiconData';

function firstCandidateCharacter(characters: string): string {
  for (let index: number = 0; index < characters.length; index++) {
    const value: string = characters.charAt(index);
    if (value !== ' ' && value !== ',' && value !== '\uff0c') {
      return value;
    }
  }
  return '';
}

function toT9(code: string): string {
  const normalized: string = code.trim().toLowerCase().replace(/[^a-z]/g, '');
  let result: string = '';
  for (let index: number = 0; index < normalized.length; index++) {
    const letter: string = normalized.charAt(index);
    if ('abc'.indexOf(letter) >= 0) {
      result += '2';
    } else if ('def'.indexOf(letter) >= 0) {
      result += '3';
    } else if ('ghi'.indexOf(letter) >= 0) {
      result += '4';
    } else if ('jkl'.indexOf(letter) >= 0) {
      result += '5';
    } else if ('mno'.indexOf(letter) >= 0) {
      result += '6';
    } else if ('pqrs'.indexOf(letter) >= 0) {
      result += '7';
    } else if ('tuv'.indexOf(letter) >= 0) {
      result += '8';
    } else if ('wxyz'.indexOf(letter) >= 0) {
      result += '9';
    }
  }
  return result;
}

function findFuzzyEntry(): PinyinCharEntry | undefined {
  for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length; index++) {
    const code: string = PINYIN_CHAR_ENTRIES[index].code.toLowerCase();
    if (code.startsWith('zh') || code.startsWith('ch') || code.startsWith('sh')) {
      return PINYIN_CHAR_ENTRIES[index];
    }
  }
  return undefined;
}

function firstCharacterForCode(code: string): string {
  for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length; index++) {
    if (PINYIN_CHAR_ENTRIES[index].code === code) {
      return firstCandidateCharacter(PINYIN_CHAR_ENTRIES[index].chars);
    }
  }
  return '';
}

export default function pinyinEngineTest() {
  describe('PinyinEngine', () => {
    const engine: PinyinEngine = new PinyinEngine();

    it('normalizesPinyinCode', 0, () => {
      expect(engine.normalizeCode('  L\u01da-E  ')).assertEqual('lve');
      expect(engine.normalizeCode("Xi'An")).assertEqual('xian');
    });

    it('correctsAdjacentTransposition', 0, () => {
      expect(engine.correctTransposition('qign')).assertEqual('qing');
      expect(engine.getPinyinCandidates('qign').length >= 5).assertTrue();
    });

    it('looksUpExactPhraseAndLastSyllable', 0, () => {
      expect(PHRASE_ENTRIES.length > 0).assertTrue();
      const phraseCode: string = PHRASE_ENTRIES[0].code;
      const phraseWord: string = PHRASE_ENTRIES[0].words[0];
      const candidates: string[] = engine.getPinyinCandidates(phraseCode);
      expect(candidates.indexOf(phraseWord) >= 0).assertTrue();

      const compoundCandidates: string[] = engine.getPinyinCandidates('biaoqing');
      expect(compoundCandidates.indexOf('\u8868\u60c5') >= 0).assertTrue();
      expect(compoundCandidates.indexOf(firstCharacterForCode('qing')) >= 0).assertTrue();
    });

    it('supportsFuzzyInitials', 0, () => {
      const entry: PinyinCharEntry | undefined = findFuzzyEntry();
      expect(entry !== undefined).assertTrue();
      if (entry !== undefined) {
        const fuzzyCode: string = entry.code.replace(/^zh/, 'z').replace(/^ch/, 'c').replace(/^sh/, 's');
        const expectedCharacter: string = firstCandidateCharacter(entry.chars);
        const candidates: string[] = engine.getPinyinCandidates(fuzzyCode, true);
        expect(candidates.indexOf(expectedCharacter) >= 0).assertTrue();
      }

      expect(engine.getPinyinCandidates('zan', true).indexOf(firstCharacterForCode('zhan')) >= 0).assertTrue();
      expect(engine.getPinyinCandidates('can', true).indexOf(firstCharacterForCode('chan')) >= 0).assertTrue();
      expect(engine.getPinyinCandidates('san', true).indexOf(firstCharacterForCode('shan')) >= 0).assertTrue();
    });

    it('looksUpT9Digits', 0, () => {
      expect(PINYIN_CHAR_ENTRIES.length > 0).assertTrue();
      const expectedCharacter: string = firstCandidateCharacter(PINYIN_CHAR_ENTRIES[0].chars);
      const candidates: string[] = engine.getT9Candidates(toT9(PINYIN_CHAR_ENTRIES[0].code));
      expect(candidates.indexOf(expectedCharacter) >= 0).assertTrue();
      expect(engine.getT9Candidates('7464').indexOf(firstCharacterForCode('qing')) >= 0).assertTrue();
      const zhanCharacter: string = firstCharacterForCode('zhan');
      expect(engine.getT9Candidates(toT9('zhan'), true).indexOf(zhanCharacter) >= 0).assertTrue();
      expect(engine.getT9Candidates(toT9('zan'), true).indexOf(zhanCharacter) >= 0).assertTrue();
    });

    it('looksUpStrokeCodesAndAliases', 0, () => {
      expect(STROKE_ENTRIES.length > 0).assertTrue();
      const expectedCharacter: string = firstCandidateCharacter(STROKE_ENTRIES[0].chars);
      const candidates: string[] = engine.getStrokeCandidates(STROKE_ENTRIES[0].code);
      expect(candidates.indexOf(expectedCharacter) >= 0).assertTrue();
      expect(engine.getStrokeCandidates('1').indexOf(expectedCharacter) >= 0).assertTrue();
    });

    it('suggestsEnglishWordsByPrefix', 0, () => {
      expect(ENGLISH_WORDS.length > 0).assertTrue();
      const word: string = ENGLISH_WORDS[0];
      const prefixLength: number = Math.min(2, word.length);
      const suggestions: string[] = engine.getEnglishSuggestions(word.substring(0, prefixLength).toUpperCase());
      expect(suggestions.indexOf(word) >= 0).assertTrue();
    });

    it('returnsAssociations', 0, () => {
      expect(ASSOCIATION_ENTRIES.length > 0).assertTrue();
      const nextWord: string = ASSOCIATION_ENTRIES[0].next[0];
      const associations: string[] = engine.getAssociations(ASSOCIATION_ENTRIES[0].text);
      expect(associations.indexOf(nextWord) >= 0).assertTrue();

      const requiredAssociations: string[] = engine.getAssociations('\u4f60');
      expect(requiredAssociations.indexOf('\u597d') >= 0).assertTrue();
      expect(requiredAssociations.indexOf('\u4eec') >= 0).assertTrue();
      expect(requiredAssociations.indexOf('\u7684') >= 0).assertTrue();
    });
  });
}
