import { describe, expect, it } from 'vitest';
import { localizedText, resolveLocale } from '../src/locale';

describe('locale resolution', () => {
  it('maps all supported language families', () => {
    expect(resolveLocale('en-US')).toBe('en');
    expect(resolveLocale('zh-Hans-CN')).toBe('zh-Hans');
    expect(resolveLocale('zh-Hant-TW')).toBe('zh-Hant');
    expect(resolveLocale('fr-FR')).toBe('fr');
    expect(resolveLocale('de-DE')).toBe('de');
    expect(resolveLocale('es-ES')).toBe('es');
    expect(resolveLocale('ja-JP')).toBe('ja');
  });

  it('falls back to English for unsupported languages', () => {
    expect(resolveLocale('ko-KR')).toBe('en');
    expect(resolveLocale(null)).toBe('en');
  });

  it('returns the matching localized value', () => {
    const values = ['English', '简体', '繁體', 'Français', 'Deutsch', 'Español', '日本語'];
    const args = values as [string, string, string, string, string, string, string];
    expect(localizedText('en', ...args)).toBe('English');
    expect(localizedText('zh-Hant', ...args)).toBe('繁體');
    expect(localizedText('ja', ...args)).toBe('日本語');
  });
});
