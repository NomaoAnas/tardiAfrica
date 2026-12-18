import { defineConfig } from 'astro/config';
import react from '@astrojs/react';

export default defineConfig({
  site: 'https://tardiafrica.vercel.app',
  build: { format: 'directory' },
  integrations: [react()],
});
