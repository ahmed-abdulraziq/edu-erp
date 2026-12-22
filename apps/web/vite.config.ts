import { defineConfig } from 'vitest/config';
import react from '@vitejs/plugin-react';

// في التطوير يمرّر Vite طلبات الواجهات إلى الخدمتين (compose)، فتبقى الواجهة على أصل واحد كما خلف nginx.
const core = process.env.EDU_CORE_URL ?? 'http://localhost:8081';
const sis = process.env.EDU_SIS_URL ?? 'http://localhost:8082';
const otel = process.env.EDU_OTEL_URL ?? 'http://localhost:4318';

export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173,
    proxy: {
      '/api/core': { target: core, rewrite: (p) => p.replace(/^\/api\/core/, '') },
      '/api/sis': { target: sis, rewrite: (p) => p.replace(/^\/api\/sis/, '') },
      '/otel': { target: otel, rewrite: (p) => p.replace(/^\/otel/, '') },
    },
  },
  test: {
    environment: 'jsdom',
    globals: true,
    setupFiles: ['./src/test/setup.ts'],
    css: false,
  },
});
