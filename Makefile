.PHONY: up down dev logs build restart ps shell-backend migrate

# ─── Docker ───────────────────────────────────────────────────────────────────

up:
	cd infra && docker compose up -d

dev:
	cd infra && docker compose --profile dev up -d

down:
	cd infra && docker compose down

restart:
	cd infra && docker compose restart backend

logs:
	cd infra && docker compose logs -f backend

ps:
	cd infra && docker compose ps

build:
	cd infra && docker compose build --no-cache backend

# ─── Backend ──────────────────────────────────────────────────────────────────

shell-backend:
	docker exec -it celulares_backend sh

migrate:
	docker exec -it celulares_backend npm run migration:run

# ─── Setup inicial ────────────────────────────────────────────────────────────

setup:
	@if [ ! -f infra/.env ]; then cp infra/.env.example infra/.env; echo "✓ infra/.env creado — edítalo con tus API keys"; fi
	@if [ ! -f backend-api/.env ]; then cp backend-api/.env.example backend-api/.env; echo "✓ backend-api/.env creado"; fi
