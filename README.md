# Celulares Platform

Monorepo para registro y gestión de contactos de celulares desde screenshots o ingreso manual.

## Estructura del proyecto

```
celulares-platform/
├── frontend-mobile/     # App Flutter
├── backend-api/         # API REST en NestJS
├── infra/               # Docker Compose, Nginx
└── docs/                # Arquitectura y decisiones técnicas
```

## Stack

| Capa | Tecnología |
|------|-----------|
| Frontend | Flutter 3 |
| Backend | NestJS + TypeORM |
| Base de datos | PostgreSQL 16 |
| IA | Google Gemini 1.5 Flash / GPT-4o |
| Infra | Docker + Nginx |

---

## Inicio rápido con Docker

### 1. Clonar el repositorio

```bash
git clone <repo-url>
cd celulares-platform
```

### 2. Configurar variables de entorno

```bash
cp infra/.env.example infra/.env
# Editar infra/.env con tu API key de Gemini o OpenAI
```

```env
GEMINI_API_KEY=tu_api_key_aqui
AI_PROVIDER=gemini
```

### 3. Levantar los servicios

```bash
cd infra
docker compose up -d
```

Servicios disponibles:
- **API Backend**: http://localhost:3000/api
- **PgAdmin** (solo dev): http://localhost:8080

Para levantar con PgAdmin:
```bash
docker compose --profile dev up -d
```

### 4. Verificar que funciona

```bash
curl http://localhost:3000/api/contacts
```

---

## Desarrollo local (sin Docker)

### Backend

```bash
cd backend-api
npm install

# Configurar .env
cp .env.example .env
# Editar con tus credenciales locales

# Correr en modo desarrollo
npm run start:dev
```

### Flutter

```bash
cd frontend-mobile
flutter pub get

# Para emulador Android (usa 10.0.2.2 como localhost)
# Para iOS/dispositivo real, cambiar .env con la IP de tu máquina:
# API_BASE_URL=http://192.168.x.x:3000/api

flutter run
```

---

## API Endpoints

### Contactos

| Método | Ruta | Descripción |
|--------|------|-------------|
| `GET` | `/api/contacts` | Listar contactos (con paginación y filtros) |
| `GET` | `/api/contacts/stats` | Estadísticas por área y origen |
| `GET` | `/api/contacts/:id` | Obtener un contacto |
| `POST` | `/api/contacts` | Crear contacto manual |
| `PATCH` | `/api/contacts/:id` | Actualizar contacto |
| `DELETE` | `/api/contacts/:id` | Eliminar contacto |

#### Query params para listar

```
GET /api/contacts?q=juan&area=Mercado&page=1&limit=20
```

### Uploads

| Método | Ruta | Descripción |
|--------|------|-------------|
| `POST` | `/api/uploads/screenshot` | Subir screenshot para procesamiento con IA |

#### Ejemplo subida de screenshot

```bash
curl -X POST http://localhost:3000/api/uploads/screenshot \
  -F "file=@/ruta/al/screenshot.jpg"
```

#### Respuesta exitosa

```json
{
  "success": true,
  "datosExtraidos": {
    "nombre": "Juan Perez",
    "numeroCelular": "76543210",
    "area": "Mercado",
    "confianza": "alta",
    "datosCompletos": true
  },
  "contacto": { ... },
  "created": true,
  "requiereCorreccion": false,
  "imagenUrl": "/uploads/uuid.jpg",
  "mensaje": "Contacto creado exitosamente desde screenshot"
}
```

#### Respuesta cuando la IA no detecta todos los datos

```json
{
  "success": false,
  "requiereCorreccion": true,
  "datosExtraidos": {
    "nombre": "Juan Perez",
    "numeroCelular": null,
    "area": "Otro",
    "confianza": "baja",
    "datosCompletos": false
  },
  "mensaje": "La IA no pudo extraer todos los datos. Complete la información manualmente."
}
```

---

## Modelo de base de datos

```sql
CREATE TABLE contacts (
  id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nombre          VARCHAR(255) NOT NULL,
  numero_celular  VARCHAR(50) UNIQUE NOT NULL,
  fecha_creacion  DATE,
  area            ENUM('Mercado', 'Hobby', 'Otro') DEFAULT 'Otro',
  origen_registro ENUM('screenshot', 'manual') DEFAULT 'manual',
  imagen_url      VARCHAR(500),
  notas           TEXT,
  procesamiento_error TEXT,
  created_at      TIMESTAMP DEFAULT now(),
  updated_at      TIMESTAMP DEFAULT now()
);
```

---

## Configuración de IA

### Gemini (recomendado)

1. Obtener API key en [Google AI Studio](https://aistudio.google.com)
2. Configurar en `.env`:

```env
GEMINI_API_KEY=tu_api_key
AI_PROVIDER=gemini
```

### OpenAI (alternativa)

1. Obtener API key en [platform.openai.com](https://platform.openai.com)
2. Configurar en `.env`:

```env
OPENAI_API_KEY=tu_api_key
AI_PROVIDER=openai
```

---

## Deploy en seenode.com

### Backend

1. Crear nuevo servicio Web en seenode
2. Conectar el repositorio
3. Configurar:
   - **Root directory**: `backend-api`
   - **Build command**: `npm run build`
   - **Start command**: `npm run start:prod`
4. Agregar variables de entorno desde `infra/.env`
5. Agregar servicio PostgreSQL y vincular

### Variables de entorno requeridas en producción

```
NODE_ENV=production
DB_HOST=<host-postgres-seenode>
DB_PORT=5432
DB_NAME=Celulares
DB_USER=postgres
DB_PASSWORD=<tu-password-segura>
GEMINI_API_KEY=<tu-key>
AI_PROVIDER=gemini
PORT=3000
```

---

## Migraciones (producción)

```bash
# Generar migración
npm run migration:generate -- migrations/NombreMigracion

# Ejecutar migraciones
npm run migration:run

# Revertir última migración
npm run migration:revert
```

---

## Reglas de negocio

- El `numero_celular` es **único** en la base de datos
- Cuando se sube un screenshot:
  - Si el número **ya existe** → se actualiza el registro
  - Si no existe → se crea uno nuevo
- Si la IA no detecta todos los datos, se retorna `requiereCorreccion: true` para que el usuario complete manualmente
- El campo `area` solo acepta: `Mercado`, `Hobby`, `Otro`
- Los errores de procesamiento de imagen se registran en `procesamiento_error`
