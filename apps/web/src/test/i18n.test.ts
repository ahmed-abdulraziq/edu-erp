import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import ar from '../i18n/ar.json';
import en from '../i18n/en.json';

const sources = (dir: string): string[] =>
  readdirSync(dir).flatMap((name) => {
    const path = join(dir, name);
    return statSync(path).isDirectory() ? sources(path) : /\.tsx?$/.test(name) && !name.includes('.test.') ? [path] : [];
  });

const root = join(__dirname, '..');

describe('translations', () => {
  it('have the same keys in Arabic and English', () => {
    expect(Object.keys(en).sort()).toEqual(Object.keys(ar).sort());
  });

  it('cover every key the code uses', () => {
    const used = new Set<string>();
    for (const file of sources(root)) {
      for (const match of readFileSync(file, 'utf8').matchAll(/\bt\('([a-zA-Z0-9_.]+)'/g)) used.add(match[1]!);
    }
    expect(used.size).toBeGreaterThan(50);
    const missing = [...used].filter((key) => !(key in ar));
    expect(missing).toEqual([]);
  });
});

describe('API calls', () => {
  it('go only through the clients generated from the contract', () => {
    const offenders = sources(root)
      .filter((file) => !file.endsWith(join('api', 'client.ts')))
      .filter((file) => /\bfetch\s*\(|XMLHttpRequest|axios/.test(readFileSync(file, 'utf8')));
    expect(offenders).toEqual([]);
  });
});
