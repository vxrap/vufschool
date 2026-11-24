import { existsSync, mkdirSync, readFileSync, renameSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath, URL } from 'node:url'
import vue from '@vitejs/plugin-vue'
import { defineConfig, type Plugin } from 'vite'

// Сборка кладётся прямо в Rails: ассеты — в backend/public/admin (их отдаёт статический сервер
// по /admin/assets/*), а оболочка — в backend/app/views/admin_spa/shell.html, вне public/:
// её отдаёт только AdminSpaController (no-store, CSP, noindex) на любой путь /admin/*.
const outDir = fileURLToPath(new URL('../backend/public/admin', import.meta.url))
const shellFile = fileURLToPath(new URL('../backend/app/views/admin_spa/shell.html', import.meta.url))
const backend = 'http://localhost:3000'

// index.html уносится из public/: иначе /admin/index.html (и /admin/) отдавались бы статикой
// с годовым кэшем и без заголовков контроллера.
function moveShell(): Plugin {
  return {
    name: 'vuf-admin-spa-shell',
    apply: 'build',
    closeBundle() {
      const index = join(outDir, 'index.html')
      if (!existsSync(index)) return
      mkdirSync(dirname(shellFile), { recursive: true })
      renameSync(index, shellFile)
    },
  }
}

// vite preview: адреса /admin/* отдают оболочку — как Rails.
function previewShell(): Plugin {
  return {
    name: 'vuf-admin-preview-shell',
    configurePreviewServer(server) {
      server.middlewares.use((req, res, next) => {
        const url = req.url ?? ''
        const wantsHtml = (req.headers.accept ?? '').includes('text/html')
        if (req.method === 'GET' && wantsHtml && url.startsWith('/admin') && !url.startsWith('/admin/assets/') && existsSync(shellFile)) {
          res.setHeader('Content-Type', 'text/html; charset=utf-8')
          res.setHeader('Cache-Control', 'no-store')
          res.end(readFileSync(shellFile))
          return
        }
        next()
      })
    },
  }
}

export default defineConfig({
  base: '/admin/',
  plugins: [vue(), moveShell(), previewShell()],
  resolve: {
    alias: { '@': fileURLToPath(new URL('./src', import.meta.url)) },
  },
  build: {
    outDir,
    emptyOutDir: true,
    target: 'es2022',
    assetsInlineLimit: 0,
    sourcemap: false,
  },
  server: {
    port: 5173,
    strictPort: true,
    // Host сохраняется (changeOrigin: false): Rails сверяет Origin с адресом запроса при проверке CSRF.
    proxy: {
      '/api': { target: backend },
      '/rails': { target: backend },
    },
  },
  preview: {
    port: 4173,
    proxy: {
      '/api': { target: backend },
      '/rails': { target: backend },
    },
  },
})
