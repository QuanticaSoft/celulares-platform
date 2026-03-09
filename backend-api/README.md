# Celulares API — Backend NestJS

## Instalación

```bash
npm install
cp .env.example .env
# Configurar variables en .env
npm run start:dev
```

## Variables de entorno

| Variable | Descripción | Default |
|----------|-------------|---------|
| `DB_HOST` | Host PostgreSQL | localhost |
| `DB_PORT` | Puerto PostgreSQL | 5432 |
| `DB_NAME` | Nombre de la BD | Celulares |
| `DB_USER` | Usuario PostgreSQL | postgres |
| `DB_PASSWORD` | Contraseña PostgreSQL | 456 |
| `GEMINI_API_KEY` | API Key de Gemini | — |
| `OPENAI_API_KEY` | API Key de OpenAI | — |
| `AI_PROVIDER` | Proveedor IA: `gemini` o `openai` | gemini |
| `PORT` | Puerto del servidor | 3000 |
| `NODE_ENV` | Entorno | development |

## Scripts

```bash
npm run start:dev      # Desarrollo con hot-reload
npm run build          # Compilar TypeScript
npm run start:prod     # Producción
npm run migration:run  # Ejecutar migraciones
```
