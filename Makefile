# Recipe Monster. Run `make help` for the targets.
SHELL := /bin/bash
HOST ?= recipe-monster.local
TAILSCALE_PORT ?= 8444
PORT_SUFFIX = $(if $(HTTPS_PORT),:$(HTTPS_PORT))
OP = $(shell command -v op >/dev/null && echo op run --env-file=.env.1password --)

.PHONY: help certs up down logs test check tailscale tailscale-off

help:          ## List the targets
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-14s %s\n", $$1, $$2}'

certs:         ## Make a locally trusted certificate for $(HOST) (needs mkcert)
	HOST=$(HOST) scripts/make-cert.sh

up:            ## Start the stack (HTTPS_PORT=8443 if 443 is taken)
	urls=$$(HOST=$(HOST) HTTPS_PORT=$(HTTPS_PORT) TAILSCALE_PORT=$(TAILSCALE_PORT) scripts/public-urls.sh) || exit 1; \
	PUBLIC_URL=$$urls $(OP) docker compose up -d --build
	@echo "Open https://$(HOST)$(PORT_SUFFIX)"

down:          ## Stop the stack (data is kept)
	docker compose down

logs:          ## Follow service logs
	docker compose logs -f --tail=50

test:          ## Run the unit tests
	npm test

check:         ## Validate config files without starting anything
	docker compose config --quiet
	docker run --rm -v "$$PWD/caddy/Caddyfile:/etc/caddy/Caddyfile:ro" -v "$$PWD/certs:/certs:ro" caddy:2.11.7-alpine caddy validate --config /etc/caddy/Caddyfile

tailscale:     ## Share over Tailscale Serve (pass the same HTTPS_PORT as make up)
	tailscale serve --bg --https=$(TAILSCALE_PORT) https+insecure://localhost:$(or $(HTTPS_PORT),443)
	@echo "Now run 'make up' so the QR code uses the new address"

tailscale-off: ## Stop sharing over Tailscale Serve (then run make up)
	tailscale serve --https=$(TAILSCALE_PORT) off
