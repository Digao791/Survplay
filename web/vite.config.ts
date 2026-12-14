import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'
import { fileURLToPath, URL } from 'node:url'

const BRIDGE = process.env.BRIDGE || 'http://127.0.0.1:8080'

// https://vite.dev/config/
export default defineConfig({
  plugins: [react()],
  base: './',
  resolve: { alias: { '@': fileURLToPath(new URL('./src', import.meta.url)) } },
  server: {
    proxy: {
      '/events': { target: BRIDGE, changeOrigin: true },
      '/control': BRIDGE,
      '/state': BRIDGE,
    },
  },
})
