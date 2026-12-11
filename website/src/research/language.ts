export function isChinese(path: string) {
  const base = import.meta.env.BASE_URL.replace(/\/$/, '');
  const relative = path.startsWith(base + '/') ? path.slice(base.length) : path;
  return /^\/zh(?:\/|$)/.test(relative);
}

export function translator(zh: boolean) {
  return (english: string, chinese: string) => zh ? chinese : english;
}

export function browserTranslator() {
  return translator(document.documentElement.lang.startsWith('zh'));
}
