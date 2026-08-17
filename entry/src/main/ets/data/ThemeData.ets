import { ThemeDefinition } from '../model/ImeTypes';

export const THEMES: ThemeDefinition[] = [
  { id: 'mist', name: '雾白', background: '#EEF1F5', toolbar: '#FFFFFF', keyBackground: '#FFFFFF', keyPressed: '#DCE5F2', keyText: '#18212F', accent: '#0A59F7', mutedText: '#667085', isDark: false },
  { id: 'ink', name: '墨夜', background: '#171A21', toolbar: '#20242D', keyBackground: '#2B303B', keyPressed: '#3B4352', keyText: '#F7F8FA', accent: '#78A9FF', mutedText: '#AAB2C0', isDark: true },
  { id: 'jade', name: '青玉', background: '#E9F5F1', toolbar: '#F7FCFA', keyBackground: '#FFFFFF', keyPressed: '#CBE9DF', keyText: '#173B32', accent: '#0C8B6A', mutedText: '#52756C', isDark: false },
  { id: 'ocean', name: '深海', background: '#DCECF8', toolbar: '#EDF7FF', keyBackground: '#FFFFFF', keyPressed: '#B9DDF4', keyText: '#14364D', accent: '#0878B9', mutedText: '#52758C', isDark: false },
  { id: 'sunset', name: '落日', background: '#FFF0E8', toolbar: '#FFF8F4', keyBackground: '#FFFFFF', keyPressed: '#FFD8C3', keyText: '#512A1B', accent: '#E65D24', mutedText: '#8A6658', isDark: false },
  { id: 'lavender', name: '薰衣草', background: '#F1ECFA', toolbar: '#FAF8FF', keyBackground: '#FFFFFF', keyPressed: '#DDD0F2', keyText: '#34264B', accent: '#7950C5', mutedText: '#756689', isDark: false },
  { id: 'rose', name: '樱粉', background: '#FCECF2', toolbar: '#FFF7FA', keyBackground: '#FFFFFF', keyPressed: '#F4CDDC', keyText: '#4D2635', accent: '#C94174', mutedText: '#866273', isDark: false },
  { id: 'sand', name: '暖沙', background: '#F5F0E5', toolbar: '#FCFAF5', keyBackground: '#FFFFFF', keyPressed: '#E8DDC5', keyText: '#403727', accent: '#A16A13', mutedText: '#7B705F', isDark: false },
  { id: 'forest', name: '森林', background: '#17251E', toolbar: '#203129', keyBackground: '#2A3D33', keyPressed: '#3B5748', keyText: '#F2F8F4', accent: '#68C391', mutedText: '#A9BDAF', isDark: true },
  { id: 'graphite', name: '石墨', background: '#292B30', toolbar: '#33363D', keyBackground: '#41454E', keyPressed: '#555B67', keyText: '#FFFFFF', accent: '#A9C7FF', mutedText: '#C0C4CC', isDark: true }
];

export function findTheme(id: string): ThemeDefinition {
  for (let index: number = 0; index < THEMES.length; index++) {
    if (THEMES[index].id === id) {
      return THEMES[index];
    }
  }
  return THEMES[0];
}

