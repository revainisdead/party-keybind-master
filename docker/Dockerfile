# Lua dev toolchain for PKM. WoW runs Lua 5.1, so we check against 5.1.
FROM debian:bookworm-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends lua5.1 liblua5.1-0-dev luarocks build-essential ca-certificates git \
 && luarocks install luacheck 1.2.0-1 \
 && apt-get purge -y build-essential && apt-get autoremove -y && rm -rf /var/lib/apt/lists/*
WORKDIR /src
