import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// Cabeceras de seguridad: las mismas que pone Render en producción (render.yaml).
// "vite preview" las usa en el CI para que el DAST (OWASP ZAP) pruebe lo mismo que se publica.
const cabecerasSeguras = {
  'X-Frame-Options': 'DENY',
  'X-Content-Type-Options': 'nosniff',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
};

export default defineConfig({
  plugins: [react()],
  server: { port: 5173 },
  preview: { port: 4173, headers: cabecerasSeguras },
});
