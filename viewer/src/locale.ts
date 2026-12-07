export type SupportedLocale = 'en' | 'zh-Hans' | 'zh-Hant' | 'fr' | 'de' | 'es' | 'ja';

export function resolveLocale(value: string | null | undefined): SupportedLocale {
  const normalized = String(value ?? 'en').toLowerCase().replace('_', '-');
  if (normalized.startsWith('zh')) {
    return /(?:hant|tw|hk|mo)/.test(normalized) ? 'zh-Hant' : 'zh-Hans';
  }
  if (normalized.startsWith('fr')) return 'fr';
  if (normalized.startsWith('de')) return 'de';
  if (normalized.startsWith('es')) return 'es';
  if (normalized.startsWith('ja')) return 'ja';
  return 'en';
}

export function localizedText(
  locale: SupportedLocale,
  en: string,
  zhHans: string,
  zhHant: string = zhHans,
  fr: string = en,
  de: string = en,
  es: string = en,
  ja: string = en,
): string {
  switch (locale) {
    case 'zh-Hans': return zhHans;
    case 'zh-Hant': return zhHant;
    case 'fr': return fr;
    case 'de': return de;
    case 'es': return es;
    case 'ja': return ja;
    default: return en;
  }
}
