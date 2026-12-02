import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// Cabeceras de seguridad: las mismas que pone Render en producción (render.yaml).
// "vite preview" las usa en el CI para que el DAST (OWASP ZAP) pruebe lo mismo que se publica.
const cabecerasSeguras = {
  'X-Frame-Options': 'DENY',
  'X-Content-Type-Options': 'nosniff',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
};

// Publica /version.json con el commit que se compiló (Render define RENDER_GIT_COMMIT al construir).
// El pipeline lo consulta para saber que el entorno ya sirve la versión nueva antes de escanearla con ZAP.
const versionPublicada = () => ({
  name: 'version-publicada',
  generateBundle() {
    const version = (process.env.RENDER_GIT_COMMIT || process.env.GITHUB_SHA || '').slice(0, 7) || 'local';
    this.emitFile({ type: 'asset', fileName: 'version.json', source: JSON.stringify({ ok: true, version }) });
  },
});

export default defineConfig({
  plugins: [react(), versionPublicada()],
  server: { port: 5173 },
  preview: { port: 4173, headers: cabecerasSeguras },
});
