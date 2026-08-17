import { TRADITIONAL_PAIRS, TraditionalPair } from '../data/TraditionalData';

export class TraditionalConverter {
  private static instance: TraditionalConverter = new TraditionalConverter();
  private mapping: Map<string, string> = new Map<string, string>();

  static getInstance(): TraditionalConverter {
    return TraditionalConverter.instance;
  }

  private constructor() {
    TRADITIONAL_PAIRS.forEach((pair: TraditionalPair) => {
      this.mapping.set(pair.simplified, pair.traditional);
    });
  }

  toTraditional(text: string): string {
    let result: string = '';
    for (let index: number = 0; index < text.length; index++) {
      const character: string = text[index];
      result += this.mapping.get(character) ?? character;
    }
    return result;
  }
}

