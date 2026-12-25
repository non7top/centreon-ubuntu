export DOCKER_UID := $(shell id -u)
export DOCKER_GID := $(shell id -g)

.PHONY: lint

lint:
	docker compose build lint
	docker compose run --rm lint; status=$$?; docker compose down; exit $$status
