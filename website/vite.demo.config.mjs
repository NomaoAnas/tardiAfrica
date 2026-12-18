// Construit public/mobile-demo.js : le serveur de démonstration, en un seul
// script, pour la version web de l'application mobile (/mobile).
import { defineConfig } from 'vite';

export default defineConfig({
  publicDir: false,
  build: {
    outDir: 'public',
    emptyOutDir: false,
    lib: { entry: 'src/demo-bridge.ts', name: 'TardiDemoBridge', formats: ['iife'], fileName: () => 'mobile-demo.js' },
  },
});
