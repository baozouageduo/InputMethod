import {
  ASSOCIATION_ENTRIES,
  ENGLISH_WORDS,
  PHRASE_ENTRIES,
  PINYIN_CHAR_ENTRIES,
  STROKE_ENTRIES
} from '../data/LexiconData';

const DEFAULT_CANDIDATE_LIMIT: number = 50;
const DEFAULT_SUGGESTION_LIMIT: number = 8;

/**
 * Pure in-memory lookup engine used by every keyboard layout.
 *
 * The class deliberately has no dependency on ArkUI or the input method
 * framework. This keeps lookup behavior deterministic and unit-testable.
 */
export class PinyinEngine {
  private fuzzyInitialsEnabled: boolean = false;

  setFuzzyInitialsEnabled(enabled: boolean): void {
    this.fuzzyInitialsEnabled = enabled;
  }

  isFuzzyInitialsEnabled(): boolean {
    return this.fuzzyInitialsEnabled;
  }

  /** Normalize case, separators, tone marks and u-umlaut spelling. */
  normalizeCode(input: string): string {
    let normalized: string = input.trim().toLowerCase();
    normalized = normalized.replace(/u:/g, 'v');
    normalized = normalized.replace(/[\u0101\u00e1\u01ce\u00e0]/g, 'a');
    normalized = normalized.replace(/[\u0113\u00e9\u011b\u00e8]/g, 'e');
    normalized = normalized.replace(/[\u012b\u00ed\u01d0\u00ec]/g, 'i');
    normalized = normalized.replace(/[\u014d\u00f3\u01d2\u00f2]/g, 'o');
    normalized = normalized.replace(/[\u016b\u00fa\u01d4\u00f9]/g, 'u');
    normalized = normalized.replace(/[\u01d6\u01d8\u01da\u01dc\u00fc]/g, 'v');
    return normalized.replace(/[^a-z]/g, '');
  }

  /**
   * Correct one adjacent-letter transposition when the result is a known
   * pinyin code. For example, qign is resolved to qing.
   */
  correctTransposition(input: string, fuzzyInitials?: boolean): string {
    const normalized: string = this.normalizeCode(input);
    if (normalized.length < 2) {
      return normalized;
    }

    const fuzzy: boolean = this.resolveFuzzyOption(fuzzyInitials);
    if (this.isKnownPinyinOrSuffix(normalized, fuzzy)) {
      return normalized;
    }

    for (let index: number = 0; index < normalized.length - 1; index++) {
      const swapped: string = normalized.substring(0, index) + normalized.charAt(index + 1) +
        normalized.charAt(index) + normalized.substring(index + 2);
      if (this.isKnownPinyinOrSuffix(swapped, fuzzy)) {
        return swapped;
      }
    }
    return normalized;
  }

  /** Look up full-pinyin phrases and characters for the final syllable. */
  getPinyinCandidates(input: string, fuzzyInitials?: boolean, limit?: number): string[] {
    const fuzzy: boolean = this.resolveFuzzyOption(fuzzyInitials);
    const maxCount: number = this.resolveLimit(limit, DEFAULT_CANDIDATE_LIMIT);
    if (maxCount === 0) {
      return [];
    }

    const code: string = this.correctTransposition(input, fuzzy);
    if (code.length === 0) {
      return [];
    }

    const candidates: string[] = [];
    this.appendExactPhrases(candidates, code, maxCount);
    this.appendExactCharacters(candidates, code, maxCount);

    if (fuzzy && candidates.length < maxCount) {
      this.appendFuzzyPhrases(candidates, code, maxCount);
      this.appendFuzzyCharacters(candidates, code, maxCount);
    }

    if (candidates.length < maxCount) {
      this.appendLastSyllableCharacters(candidates, code, fuzzy, maxCount);
    }
    return candidates;
  }

  /** Compatibility alias for callers that use the generic candidate name. */
  getCandidates(input: string, fuzzyInitials?: boolean, limit?: number): string[] {
    return this.getPinyinCandidates(input, fuzzyInitials, limit);
  }

  /** Look up phrases and syllables using the standard T9 2-9 mapping. */
  getT9Candidates(input: string, fuzzyInitials?: boolean, limit?: number): string[] {
    const digits: string = this.normalizeT9Digits(input);
    const maxCount: number = this.resolveLimit(limit, DEFAULT_CANDIDATE_LIMIT);
    if (digits.length === 0 || maxCount === 0) {
      return [];
    }

    const fuzzy: boolean = this.resolveFuzzyOption(fuzzyInitials);
    const candidates: string[] = [];

    for (let index: number = 0; index < PHRASE_ENTRIES.length && candidates.length < maxCount; index++) {
      if (this.isT9ExactMatch(PHRASE_ENTRIES[index].code, digits, fuzzy)) {
        this.appendWords(candidates, PHRASE_ENTRIES[index].words, maxCount);
      }
    }
    for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length && candidates.length < maxCount; index++) {
      if (this.isT9ExactMatch(PINYIN_CHAR_ENTRIES[index].code, digits, fuzzy)) {
        this.appendCharacters(candidates, PINYIN_CHAR_ENTRIES[index].chars, maxCount);
      }
    }

    this.appendT9LastSyllableCharacters(candidates, digits, fuzzy, maxCount);

    // Prefix matches make the T9 panel useful before a complete syllable or
    // phrase has been entered. Exact results stay at the front.
    for (let index: number = 0; index < PHRASE_ENTRIES.length && candidates.length < maxCount; index++) {
      if (this.isT9PrefixMatch(PHRASE_ENTRIES[index].code, digits, fuzzy)) {
        this.appendWords(candidates, PHRASE_ENTRIES[index].words, maxCount);
      }
    }
    for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length && candidates.length < maxCount; index++) {
      if (this.isT9PrefixMatch(PINYIN_CHAR_ENTRIES[index].code, digits, fuzzy)) {
        this.appendCharacters(candidates, PINYIN_CHAR_ENTRIES[index].chars, maxCount);
      }
    }
    return candidates;
  }

  /** Look up five-stroke codes. Numeric and h/s/p/n/z aliases are accepted. */
  getStrokeCandidates(input: string, limit?: number): string[] {
    const code: string = this.normalizeStrokeCode(input);
    const maxCount: number = this.resolveLimit(limit, DEFAULT_CANDIDATE_LIMIT);
    if (code.length === 0 || maxCount === 0) {
      return [];
    }

    const candidates: string[] = [];
    for (let index: number = 0; index < STROKE_ENTRIES.length && candidates.length < maxCount; index++) {
      const entryCode: string = this.normalizeStrokeCode(STROKE_ENTRIES[index].code);
      if (entryCode === code) {
        this.appendCharacters(candidates, STROKE_ENTRIES[index].chars, maxCount);
      }
    }
    for (let index: number = 0; index < STROKE_ENTRIES.length && candidates.length < maxCount; index++) {
      const entryCode: string = this.normalizeStrokeCode(STROKE_ENTRIES[index].code);
      if (entryCode.length > code.length && entryCode.startsWith(code)) {
        this.appendCharacters(candidates, STROKE_ENTRIES[index].chars, maxCount);
      }
    }
    return candidates;
  }

  /** Return case-insensitive English prefix suggestions, with exact match first. */
  getEnglishSuggestions(prefix: string, limit?: number): string[] {
    const normalized: string = prefix.trim().toLowerCase();
    const maxCount: number = this.resolveLimit(limit, DEFAULT_SUGGESTION_LIMIT);
    if (normalized.length === 0 || maxCount === 0) {
      return [];
    }

    const suggestions: string[] = [];
    for (let index: number = 0; index < ENGLISH_WORDS.length && suggestions.length < maxCount; index++) {
      if (ENGLISH_WORDS[index].toLowerCase() === normalized) {
        this.appendUnique(suggestions, ENGLISH_WORDS[index], maxCount);
      }
    }
    for (let index: number = 0; index < ENGLISH_WORDS.length && suggestions.length < maxCount; index++) {
      const word: string = ENGLISH_WORDS[index];
      if (word.toLowerCase().startsWith(normalized)) {
        this.appendUnique(suggestions, word, maxCount);
      }
    }
    return suggestions;
  }

  /** Return next-word associations for an exact or longest suffix match. */
  getAssociations(text: string, limit?: number): string[] {
    const normalized: string = text.trim().toLowerCase();
    const maxCount: number = this.resolveLimit(limit, DEFAULT_SUGGESTION_LIMIT);
    if (normalized.length === 0 || maxCount === 0) {
      return [];
    }

    const associations: string[] = [];
    for (let index: number = 0; index < ASSOCIATION_ENTRIES.length && associations.length < maxCount; index++) {
      if (ASSOCIATION_ENTRIES[index].text.trim().toLowerCase() === normalized) {
        this.appendWords(associations, ASSOCIATION_ENTRIES[index].next, maxCount);
      }
    }
    if (associations.length > 0) {
      return associations;
    }

    let longestSuffixLength: number = 0;
    for (let index: number = 0; index < ASSOCIATION_ENTRIES.length; index++) {
      const associationText: string = ASSOCIATION_ENTRIES[index].text.trim().toLowerCase();
      if (normalized.endsWith(associationText) && associationText.length > longestSuffixLength) {
        longestSuffixLength = associationText.length;
      }
    }
    for (let index: number = 0; index < ASSOCIATION_ENTRIES.length && associations.length < maxCount; index++) {
      const associationText: string = ASSOCIATION_ENTRIES[index].text.trim().toLowerCase();
      if (associationText.length === longestSuffixLength && normalized.endsWith(associationText)) {
        this.appendWords(associations, ASSOCIATION_ENTRIES[index].next, maxCount);
      }
    }
    return associations;
  }

  private appendExactPhrases(candidates: string[], code: string, limit: number): void {
    for (let index: number = 0; index < PHRASE_ENTRIES.length && candidates.length < limit; index++) {
      if (this.normalizeCode(PHRASE_ENTRIES[index].code) === code) {
        this.appendWords(candidates, PHRASE_ENTRIES[index].words, limit);
      }
    }
  }

  private appendExactCharacters(candidates: string[], code: string, limit: number): void {
    for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length && candidates.length < limit; index++) {
      if (this.normalizeCode(PINYIN_CHAR_ENTRIES[index].code) === code) {
        this.appendCharacters(candidates, PINYIN_CHAR_ENTRIES[index].chars, limit);
      }
    }
  }

  private appendFuzzyPhrases(candidates: string[], code: string, limit: number): void {
    const fuzzyCode: string = this.toFuzzyKey(code);
    for (let index: number = 0; index < PHRASE_ENTRIES.length && candidates.length < limit; index++) {
      const entryCode: string = this.normalizeCode(PHRASE_ENTRIES[index].code);
      if (entryCode !== code && this.toFuzzyKey(entryCode) === fuzzyCode) {
        this.appendWords(candidates, PHRASE_ENTRIES[index].words, limit);
      }
    }
  }

  private appendFuzzyCharacters(candidates: string[], code: string, limit: number): void {
    const fuzzyCode: string = this.toFuzzyKey(code);
    for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length && candidates.length < limit; index++) {
      const entryCode: string = this.normalizeCode(PINYIN_CHAR_ENTRIES[index].code);
      if (entryCode !== code && this.toFuzzyKey(entryCode) === fuzzyCode) {
        this.appendCharacters(candidates, PINYIN_CHAR_ENTRIES[index].chars, limit);
      }
    }
  }

  private appendLastSyllableCharacters(candidates: string[], code: string, fuzzy: boolean, limit: number): void {
    const queryKey: string = fuzzy ? this.toFuzzyKey(code) : code;
    let longestLength: number = 0;
    for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length; index++) {
      const entryCode: string = this.normalizeCode(PINYIN_CHAR_ENTRIES[index].code);
      const entryKey: string = fuzzy ? this.toFuzzyKey(entryCode) : entryCode;
      if (queryKey.endsWith(entryKey) && entryKey.length > longestLength) {
        longestLength = entryKey.length;
      }
    }
    if (longestLength === 0) {
      return;
    }
    for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length && candidates.length < limit; index++) {
      const entryCode: string = this.normalizeCode(PINYIN_CHAR_ENTRIES[index].code);
      const entryKey: string = fuzzy ? this.toFuzzyKey(entryCode) : entryCode;
      if (entryKey.length === longestLength && queryKey.endsWith(entryKey)) {
        this.appendCharacters(candidates, PINYIN_CHAR_ENTRIES[index].chars, limit);
      }
    }
  }

  private appendT9LastSyllableCharacters(candidates: string[], digits: string, fuzzy: boolean,
    limit: number): void {
    let longestLength: number = 0;
    for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length; index++) {
      const standardDigits: string = this.toT9Code(PINYIN_CHAR_ENTRIES[index].code, false);
      if (digits.endsWith(standardDigits) && standardDigits.length > longestLength) {
        longestLength = standardDigits.length;
      }
      const fuzzyDigits: string = fuzzy ? this.toT9Code(PINYIN_CHAR_ENTRIES[index].code, true) : '';
      if (fuzzyDigits.length > 0 && digits.endsWith(fuzzyDigits) && fuzzyDigits.length > longestLength) {
        longestLength = fuzzyDigits.length;
      }
    }
    for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length && candidates.length < limit; index++) {
      const standardDigits: string = this.toT9Code(PINYIN_CHAR_ENTRIES[index].code, false);
      const fuzzyDigits: string = fuzzy ? this.toT9Code(PINYIN_CHAR_ENTRIES[index].code, true) : '';
      const standardMatch: boolean = standardDigits.length === longestLength && digits.endsWith(standardDigits);
      const fuzzyMatch: boolean = fuzzyDigits.length === longestLength && digits.endsWith(fuzzyDigits);
      if (standardMatch || fuzzyMatch) {
        this.appendCharacters(candidates, PINYIN_CHAR_ENTRIES[index].chars, limit);
      }
    }
  }

  private isKnownPinyinOrSuffix(code: string, fuzzy: boolean): boolean {
    const queryKey: string = fuzzy ? this.toFuzzyKey(code) : code;
    for (let index: number = 0; index < PHRASE_ENTRIES.length; index++) {
      const entryCode: string = this.normalizeCode(PHRASE_ENTRIES[index].code);
      const entryKey: string = fuzzy ? this.toFuzzyKey(entryCode) : entryCode;
      if (queryKey === entryKey) {
        return true;
      }
    }
    for (let index: number = 0; index < PINYIN_CHAR_ENTRIES.length; index++) {
      const entryCode: string = this.normalizeCode(PINYIN_CHAR_ENTRIES[index].code);
      const entryKey: string = fuzzy ? this.toFuzzyKey(entryCode) : entryCode;
      if (queryKey === entryKey || (entryKey.length >= 2 && queryKey.length > entryKey.length &&
        queryKey.endsWith(entryKey))) {
        return true;
      }
    }
    return false;
  }

  private toFuzzyKey(code: string): string {
    return this.normalizeCode(code).replace(/zh/g, 'z').replace(/ch/g, 'c').replace(/sh/g, 's');
  }

  private normalizeT9Digits(input: string): string {
    let digits: string = '';
    for (let index: number = 0; index < input.length; index++) {
      const value: string = input.charAt(index);
      if (value >= '2' && value <= '9') {
        digits += value;
      }
    }
    return digits;
  }

  private toT9Code(code: string, fuzzy: boolean): string {
    const normalized: string = fuzzy ? this.toFuzzyKey(code) : this.normalizeCode(code);
    let digits: string = '';
    for (let index: number = 0; index < normalized.length; index++) {
      const letter: string = normalized.charAt(index);
      if ('abc'.indexOf(letter) >= 0) {
        digits += '2';
      } else if ('def'.indexOf(letter) >= 0) {
        digits += '3';
      } else if ('ghi'.indexOf(letter) >= 0) {
        digits += '4';
      } else if ('jkl'.indexOf(letter) >= 0) {
        digits += '5';
      } else if ('mno'.indexOf(letter) >= 0) {
        digits += '6';
      } else if ('pqrs'.indexOf(letter) >= 0) {
        digits += '7';
      } else if ('tuv'.indexOf(letter) >= 0) {
        digits += '8';
      } else if ('wxyz'.indexOf(letter) >= 0) {
        digits += '9';
      }
    }
    return digits;
  }

  private isT9ExactMatch(code: string, digits: string, fuzzy: boolean): boolean {
    if (this.toT9Code(code, false) === digits) {
      return true;
    }
    return fuzzy && this.toT9Code(code, true) === digits;
  }

  private isT9PrefixMatch(code: string, digits: string, fuzzy: boolean): boolean {
    const standardDigits: string = this.toT9Code(code, false);
    if (standardDigits.length > digits.length && standardDigits.startsWith(digits)) {
      return true;
    }
    const fuzzyDigits: string = fuzzy ? this.toT9Code(code, true) : '';
    return fuzzyDigits.length > digits.length && fuzzyDigits.startsWith(digits);
  }

  private normalizeStrokeCode(input: string): string {
    let code: string = '';
    const normalized: string = input.trim().toLowerCase();
    for (let index: number = 0; index < normalized.length; index++) {
      const stroke: string = normalized.charAt(index);
      if (stroke >= '1' && stroke <= '5') {
        code += stroke;
      } else if (stroke === 'h' || stroke === '\u4e00') {
        code += '1';
      } else if (stroke === 's' || stroke === '\u4e28') {
        code += '2';
      } else if (stroke === 'p' || stroke === '\u4e3f') {
        code += '3';
      } else if (stroke === 'n' || stroke === 'd' || stroke === '\u4e36') {
        code += '4';
      } else if (stroke === 'z' || stroke === '\u4e59') {
        code += '5';
      }
    }
    return code;
  }

  private appendCharacters(target: string[], characters: string, limit: number): void {
    for (let index: number = 0; index < characters.length && target.length < limit; index++) {
      const character: string = characters.charAt(index);
      if (character !== ' ' && character !== ',' && character !== '\uff0c') {
        this.appendUnique(target, character, limit);
      }
    }
  }

  private appendWords(target: string[], words: string[], limit: number): void {
    for (let index: number = 0; index < words.length && target.length < limit; index++) {
      this.appendUnique(target, words[index], limit);
    }
  }

  private appendUnique(target: string[], value: string, limit: number): void {
    if (value.length > 0 && target.length < limit && target.indexOf(value) < 0) {
      target.push(value);
    }
  }

  private resolveFuzzyOption(fuzzyInitials?: boolean): boolean {
    return fuzzyInitials === undefined ? this.fuzzyInitialsEnabled : fuzzyInitials;
  }

  private resolveLimit(limit: number | undefined, defaultLimit: number): number {
    if (limit === undefined) {
      return defaultLimit;
    }
    return Math.max(0, Math.floor(limit));
  }
}

export const pinyinEngine: PinyinEngine = new PinyinEngine();

export default PinyinEngine;
