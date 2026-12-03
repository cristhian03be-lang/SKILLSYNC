# SKILLSYNC · Encaja

Plataforma web (stack MERN) que le muestra a un estudiante o egresado **qué competencias le faltan** para entrar a un puesto de entrada, comparando su perfil y su CV con lo que piden las ofertas reales del mercado laboral peruano.

## En línea (producción)

| Parte | URL |
|---|---|
| Web (React) | https://encaja-web-mw4n.onrender.com |
| API (Express) | https://encaja-api.onrender.com/api/salud |

El entorno de **desarrollo** (`encaja-web-dev` / `encaja-api-dev`) está explicado más abajo, en la sección Entornos.

> Plan gratis de Render: el servidor se duerme tras 15 min sin uso y tarda ~1 min en despertar. Los datos (usuarios, progreso, CV) se guardan de forma permanente en MongoDB Atlas; al iniciar, la API carga sola lo que falte (carreras, administrador y ofertas de muestra) sin borrar nada.

## Tres interfaces

| Interfaz | Ruta | Para quién |
|---|---|---|
| Portal del usuario | `/` | Estudiantes y egresados: carrera, % de encaje, ruta de aprendizaje, CV |
| Panel administrativo | `/admin` | Administradores: métricas, carreras, usuarios, auditoría |
| Panel de scraping | `/scraping` | Administradores: ofertas de Jooble, Computrabajo y Bumeran |

## Estructura

```
.
├── encaja-mern/encaja-mern/
│   ├── server/   API Express + Mongoose + scraping (detalle en su README)
│   └── client/   React + Vite + React Router
├── .github/
│   ├── workflows/ci.yml       CI/CD: pruebas, SAST, DAST y despliegue por entorno
│   ├── scripts/               espera a que el entorno corra el commit nuevo
│   └── dependabot.yml         actualizaciones semanales de librerías y acciones
├── .zap/                      DAST: script de OWASP ZAP y reglas que bloquean (reglas.tsv)
└── render.yaml                Blueprint de Render: producción + desarrollo
```

Cómo correrlo en local, la API, la matriz de riesgos → requisitos → pruebas y la cobertura están en [`encaja-mern/encaja-mern/README.md`](encaja-mern/encaja-mern/README.md).

## Entornos

| | Desarrollo local | Desarrollo (Render) | Producción (Render) |
|---|---|---|---|
| Rama | cualquiera | `Develop` | `main` |
| API | `localhost:4000` | `encaja-api-dev` | `encaja-api` |
| Web | `localhost:5173` | `encaja-web-dev` (etiqueta **DESARROLLO**) | `encaja-web` |
| `APP_ENV` | `desarrollo` | `desarrollo` | `produccion` |
| Base de datos | Docker (`docker compose up -d`) o `MONGO_EMBEBIDO=true` (temporal) | MongoDB Atlas, base `encaja_dev` (permanente) | MongoDB Atlas, base `encaja_prod` (permanente) |
| Secretos | `.env` local (nunca se sube) | generados por Render, distintos a producción | generados por Render |
| Scraping automático | apagado | apagado (solo manual) | diario 06:00 |
| Se despliega | a mano (`npm run dev`) | pipeline, si pasa todo | pipeline, si pasa todo |

`GET /api/salud` responde el entorno y el commit que está corriendo, por ejemplo `{"ok":true,"entorno":"desarrollo","version":"a1b2c3d"}`.

**Desarrollo local** (en `encaja-mern/encaja-mern/`):

```bash
cd server && cp .env.example .env   # completar JWT_SECRET y ADMIN_PASSWORD
npm install && npm run dev          # API en http://localhost:4000
cd ../client && cp .env.example .env
npm install && npm run dev          # web en http://localhost:5173
```

**Flujo de cambios:** rama de trabajo → pull request a `Develop` → se publica en **desarrollo** y se escanea con ZAP → pull request de `Develop` a `main` → se publica en **producción**.

## CI/CD (GitHub Actions)

Cada push y pull request corre:

| Job | Tipo | Qué hace | ¿Bloquea? |
|---|---|---|---|
| `secretos` | Secretos | gitleaks revisa que no se suban credenciales | Sí |
| `api` | Pruebas | 110 pruebas (unitarias, integración y seguridad), cobertura mínima **85 %** | Sí |
| `cliente` | Build | build de React | Sí |
| `analisis-estatico` | **SAST** | ESLint + `eslint-plugin-security` y `npm audit --audit-level=high` en API y cliente | Sí |
| `semgrep` | **SAST** | Semgrep con reglas OWASP Top 10, Node, Express y React; reporte SARIF | No (reporte) |
| `dast` | **DAST** | levanta la API (modo producción) y la web dentro del CI y las ataca con OWASP ZAP baseline | Sí |
| `despliegue-desarrollo` | Deploy + **DAST** | solo en `Develop`: despliega `encaja-api-dev` y `encaja-web-dev`, espera a que sirvan el commit nuevo y corre ZAP contra las URLs publicadas | Sí |
| `despliegue-produccion` | Deploy + **DAST** | solo en `main`: despliega `encaja-api` y `encaja-web` (con aprobación si el entorno la pide), verifica y corre ZAP (reporte) | — |

Para saber que el entorno ya corre la versión nueva, la API responde el commit en `/api/salud` y la web en `/version.json`.

**SAST vs DAST:** el SAST lee el código sin ejecutarlo (encuentra `eval`, regex peligrosas, librerías vulnerables). El DAST no ve el código: ataca la app en ejecución por HTTP, como un atacante externo (cabeceras faltantes, errores expuestos, cookies inseguras). Las reglas de ZAP que rompen el pipeline están en [`.zap/reglas.tsv`](.zap/reglas.tsv). Los reportes (HTML y JSON) quedan como artefactos de cada ejecución y el resumen sale en la pestaña *Summary*.

### Configuración en GitHub (Settings)

**Settings → Secrets and variables → Actions** (pestañas *Secrets* y *Variables*). Los entornos `desarrollo` y `produccion` se crean solos en **Settings → Environments** la primera vez que corre cada despliegue; en `produccion` se puede activar *Required reviewers* para aprobar cada pase a producción.

| Tipo | Nombre | Valor |
|---|---|---|
| Secret | `RENDER_DEPLOY_HOOK_URL` | deploy hook de `encaja-api` |
| Secret | `RENDER_WEB_DEPLOY_HOOK_URL` | deploy hook de `encaja-web` |
| Secret | `DEV_RENDER_DEPLOY_HOOK_URL` | deploy hook de `encaja-api-dev` |
| Secret | `DEV_RENDER_WEB_DEPLOY_HOOK_URL` | deploy hook de `encaja-web-dev` |
| Variable | `PROD_API_URL` / `PROD_WEB_URL` | URLs de producción |
| Variable | `DEV_API_URL` / `DEV_WEB_URL` | URLs de desarrollo |

Si falta un secreto o una variable, el pipeline no falla: avisa y omite ese paso.

## Despliegue (Render)

`render.yaml` crea cuatro servicios (dos por entorno):

- **encaja-api** / **encaja-api-dev**: Node 20, `npm start`. Se conectan a **MongoDB Atlas** con `MONGO_URI` (secreto, solo en el panel de Render; una base por entorno: `encaja_prod` y `encaja_dev`), así que los usuarios y su progreso no se pierden al reiniciar. Al iniciar corren el seed idempotente (solo inserta lo que falta). Con `MONGO_EMBEBIDO=true` levantan un MongoDB temporal dentro del servidor (se borra al reiniciar; lo usa el DAST del CI). `autoDeploy: false`: solo los despliega el pipeline.
- **encaja-web** / **encaja-web-dev**: sitio estático (Vite) con rewrite a `index.html` para React Router y cabeceras de seguridad (`X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`). También `autoDeploy: false`: solo las publica el pipeline.

`JWT_SECRET` y `ADMIN_PASSWORD` los genera Render por servicio (distintos en cada entorno) y viven solo en su panel (Environment), nunca en el repositorio. En los servicios nuevos hay que completar a mano `CLIENT_ORIGIN` (API) y `VITE_API_URL` (web).

## Equipo

Proyecto del curso Arquitectura de Aplicaciones, UPC.
