# Party Target Master — dev commands
#   make docker-check  is Docker (and the rest) ready? Run first on a new machine.
#   make dev           lint + unit tests, then copy the addon into WoW Forever. Then /reload in game.
#   make dev-forever   same as make dev
#   make dev-retail    lint + unit tests, then copy into Retail (testing; adds Retail's number to that copy's TOC)
#   make test          unit tests only (plain code, no game): tests/test_*.lua
#   make deploy        copy only into Forever, skip the lint (deploy-forever / deploy-retail too)
#   make check         Lua 5.1 syntax + luacheck in Docker
#   make image         force-rebuild the Docker lint image

.PHONY: dev dev-forever dev-retail deploy deploy-forever deploy-retail check test image docker-check help
.DEFAULT_GOAL := help

dev: dev-forever

dev-forever: check test deploy-forever

dev-retail: check test deploy-retail

deploy: deploy-forever

deploy-forever:
	@WOW_FLAVOR=_forever_ scripts/deploy-local.sh

deploy-retail:
	@WOW_FLAVOR=_retail_ scripts/deploy-local.sh

check:
	@scripts/check.sh

test:
	@scripts/test.sh

docker-check:
	@scripts/docker-check.sh

image:
	@scripts/check.sh --rebuild

help:
	@grep -E '^#   make' Makefile | sed 's/^#   //'
