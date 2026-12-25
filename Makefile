export DOCKER_UID := $(shell id -u)
export DOCKER_GID := $(shell id -g)
include upstream.env
export COLLECT_VERSION COMMON_VERSION COLLECT_COMMIT PKG_RELEASE

.PHONY: lint collect pnp4nagios install-test

install-test:
	docker compose run --rm install-test; status=$$?; docker compose down; exit $$status

pnp4nagios:
	mkdir -p dist
	docker compose build pnp4nagios
	docker compose run --rm pnp4nagios; status=$$?; docker compose down; exit $$status

collect:
	mkdir -p dist
	docker compose build collect
	docker compose run --rm collect; status=$$?; docker compose down; exit $$status

lint:
	docker compose build lint
	docker compose run --rm lint; status=$$?; docker compose down; exit $$status
