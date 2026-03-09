# Arquitectura Técnica — Celulares Platform

## Diagrama de flujo

```
┌─────────────┐    screenshot/manual    ┌──────────────────┐
│             │ ──────────────────────► │                  │
│  Flutter    │                         │   NestJS API     │
│   App       │ ◄────────────────────── │   :3000/api      │
│             │    respuesta JSON       │                  │
└─────────────┘                         └──────────────────┘
                                               │      │
                                        IA     │      │  DB
                                        ▼      │      ▼
                                  ┌──────────┐ │ ┌──────────┐
                                  │ Gemini   │ │ │ PostgreSQL│
                                  │  /GPT-4o │ │ │ :5432    │
                                  └──────────┘ │ └──────────┘
                                               │
                                        uploads│
                                               ▼
                                        /uploads/*.jpg
```

## Módulos NestJS

```
src/
├── app.module.ts              # Módulo raíz — conecta todo
├── main.ts                    # Bootstrap, CORS, pipes globales
├── common/
│   └── filters/
│       └── http-exception.filter.ts  # Manejo unificado de errores
├── config/
│   └── database.config.ts    # DataSource para migraciones CLI
└── modules/
    ├── contacts/              # CRUD de contactos
    │   ├── entities/contact.entity.ts
    │   ├── dto/create-contact.dto.ts
    │   ├── dto/update-contact.dto.ts
    │   ├── dto/search-contact.dto.ts
    │   ├── contacts.service.ts
    │   ├── contacts.controller.ts
    │   └── contacts.module.ts
    ├── uploads/               # Recibe imágenes, orquesta el flujo
    │   ├── uploads.service.ts
    │   ├── uploads.controller.ts
    │   └── uploads.module.ts
    └── ai-processing/         # Servicio de extracción con IA
        ├── ai-processing.service.ts
        └── ai-processing.module.ts
```

## Decisiones de diseño

### TypeORM synchronize en desarrollo
En `NODE_ENV=development`, TypeORM sincroniza el esquema automáticamente.
En producción se usan migraciones explícitas para control total.

### Upsert por número celular
El flujo de screenshot usa `upsertByNumeroCelular` en lugar de `create` puro,
para actualizar silenciosamente si el número ya existe, evitando duplicados.

### IA dinámica (Gemini / OpenAI)
El proveedor se selecciona por variable de entorno `AI_PROVIDER`.
Ambos comparten la misma interfaz `ExtractedContactData` para que el
resto del sistema no dependa del proveedor específico.

### Multer + diskStorage
Las imágenes se guardan en disco (no en DB) con nombres UUID.
Se sirven como archivos estáticos desde `/uploads/`.
En producción se puede reemplazar por S3/GCS cambiando solo el storage de Multer.

### Validación en dos capas
1. `class-validator` en DTOs (backend) — garantiza tipos y formatos correctos
2. La IA no es confiable: su respuesta siempre pasa por `parseAIResponse()` antes de usarse

## Flutter — Estado y navegación

```
HomeScreen (NavigationBar)
├── ContactsListScreen  — lista paginada con búsqueda y filtros
├── UploadScreenshotScreen — selección de imagen + llamada a IA
└── ManualEntryScreen  — formulario de registro directo
         ▼ (navega a)
    ContactDetailScreen — ver / editar / eliminar
```

Estado: `Provider<ApiService>` — sin gestión de estado compleja,
el estado de cada pantalla es local (`StatefulWidget`).
Apropiado para la escala actual; se puede migrar a Riverpod si crece.

## Endpoints y contratos

Ver README.md para tabla completa de endpoints.

## Seguridad (mínimo viable)

- CORS configurado para permitir la app móvil
- Validación de tipos de archivo en Multer (solo imágenes)
- Límite de tamaño de archivo: 10MB
- Las API keys de IA solo viven en variables de entorno, nunca en código

## Roadmap futuro

- [ ] Autenticación JWT (`auth` module en NestJS)
- [ ] Historial de cambios por contacto
- [ ] Almacenamiento en S3/GCS para producción
- [ ] Push notifications cuando la IA termina de procesar
- [ ] Modo offline en Flutter con sincronización posterior
