# Party Keybind Master — dev commands
#   make docker-check  is Docker (and the rest) ready? Run first on a new machine.
#   make dev           lint, then copy the addon into WoW (_forever_). Then /reload in game.
#   make deploy        copy only, skip the lint
#   make check         Lua 5.1 syntax + luacheck in Docker
#   make image         force-rebuild the Docker lint image
# Override the target install:  make dev WOW_FLAVOR=_retail_

WOW_FLAVOR ?= _forever_
export WOW_FLAVOR

.PHONY: dev deploy check image docker-check help
.DEFAULT_GOAL := help

dev: check deploy

deploy:
	@scripts/deploy-local.sh

check:
	@scripts/check.sh

docker-check:
	@scripts/docker-check.sh

image:
	@scripts/check.sh --rebuild

help:
	@grep -E '^#   make' Makefile | sed 's/^#   //'
