import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// Relative asset URLs for nui://; nothing inlined (fxmanifest lists files by extension)
export default defineConfig({
  base: './',
  plugins: [react()],
  build: {
    outDir: 'dist',
    assetsDir: 'assets',
    emptyOutDir: true,
    target: 'chrome96',
    assetsInlineLimit: 0,
    rollupOptions: {
      output: {
        entryFileNames: 'assets/[name]-[hash].js',
        chunkFileNames: 'assets/[name]-[hash].js',
        assetFileNames: 'assets/[name]-[hash][extname]',
      },
    },
  },
  server: {
    port: 5291,
    strictPort: true,
  },
});
