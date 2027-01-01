import '@testing-library/jest-dom/vitest';
import { cleanup } from '@testing-library/react';
import { afterEach, beforeEach } from 'vitest';
import { applyLocale } from '../i18n';

// ما تحتاجه Mantine من المتصفح ولا يوفره jsdom
Object.defineProperty(window, 'matchMedia', {
  writable: true,
  value: (query: string) => ({
    matches: false, media: query, onchange: null,
    addListener: () => undefined, removeListener: () => undefined,
    addEventListener: () => undefined, removeEventListener: () => undefined, dispatchEvent: () => false,
  }),
});
window.ResizeObserver = class {
  observe() {}
  unobserve() {}
  disconnect() {}
};
window.HTMLElement.prototype.scrollIntoView = () => undefined;

// الاختبارات بالعربية، لغة الواجهة الافتراضية (jsdom يعلن الإنجليزية)
beforeEach(() => applyLocale('ar'));

afterEach(() => {
  cleanup();
  sessionStorage.clear();
  localStorage.clear();
});
