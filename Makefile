export DOCKER_UID := $(shell id -u)
export DOCKER_GID := $(shell id -g)
include upstream.env
export COLLECT_VERSION COMMON_VERSION COLLECT_COMMIT GORGONE_VERSION GORGONE_COMMIT LUACURL_VERSION LUACURL_COMMIT LUACURL_RELEASE WEB_VERSION WEB_COMMIT PKG_RELEASE

.PHONY: lint collect gorgone pnp4nagios perl-libs install-test gorgone-test perl-test lua-curl lua-curl-test web web-test

gorgone:
	mkdir -p dist
	docker compose build gorgone
	docker compose run --rm gorgone; status=$$?; docker compose down; exit $$status

# needs the packages of both gorgone and perl-libs in dist/
gorgone-test:
	docker compose run --rm install-test bash /tests/gorgone-test.sh; status=$$?; docker compose down; exit $$status

lua-curl:
	mkdir -p dist
	docker compose build lua-curl
	docker compose run --rm lua-curl; status=$$?; docker compose down; exit $$status

lua-curl-test:
	docker compose run --rm install-test bash /tests/lua-curl-test.sh; status=$$?; docker compose down; exit $$status

web:
	mkdir -p dist
	docker compose build web
	docker compose run --rm web; status=$$?; docker compose down; exit $$status

# needs the packages of every other target in dist/
web-test:
	docker compose run --rm install-test bash /tests/web-test.sh; status=$$?; docker compose down; exit $$status

perl-libs:
	mkdir -p dist
	docker compose build perl-libs
	docker compose run --rm perl-libs; status=$$?; docker compose down; exit $$status

perl-test:
	docker compose run --rm install-test bash /tests/perl-test.sh; status=$$?; docker compose down; exit $$status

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
