#!/usr/bin/env bash
# Pre-flight check before `make dev`: is Docker (and the rest of the dev loop) ready?
#   scripts/docker-check.sh            # full check (asks GitHub for latest versions)
#   scripts/docker-check.sh --offline  # skip the "newer version available" lookups
# Exit code: 0 = ready (warnings allowed), 1 = something must be fixed first.
set -uo pipefail

MIN_ENGINE="23.0"   # BuildKit is the default builder from 23.0 on
IMAGE="pkm-lua:dev"
WOW_ROOT="${WOW_ROOT:-/mnt/c/Program Files (x86)/World of Warcraft}"
WOW_FLAVOR="${WOW_FLAVOR:-_forever_}"
OFFLINE=0; [[ "${1:-}" == "--offline" ]] && OFFLINE=1

if [[ -t 1 ]]; then G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; B=$'\e[1m'; D=$'\e[2m'; N=$'\e[0m'; else G= Y= R= B= D= N=; fi
fails=0; warns=0
ok()   { printf "  ${G}OK${N}    %s\n" "$*"; }
warn() { printf "  ${Y}WARN${N}  %s\n" "$*"; warns=$((warns + 1)); }
fail() { printf "  ${R}FAIL${N}  %s\n" "$*"; fails=$((fails + 1)); }
info() { printf "  ${D}..${N}    %s\n" "$*"; }
hint() { printf "        ${D}-> %s${N}\n" "$*"; }
section() { printf "\n${B}%s${N}\n" "$*"; }

# version_lt A B  -> true if A < B (semver-ish, via sort -V)
version_lt() { [[ "$1" != "$2" && "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -1)" == "$1" ]]; }

# latest_release owner/repo  -> prints version without leading "v" / "docker-v", or nothing
latest_release() {
  (( OFFLINE )) && return 0
  command -v curl >/dev/null || return 0
  curl -fsS --max-time 5 "https://api.github.com/repos/$1/releases/latest" 2>/dev/null \
    | grep -m1 '"tag_name"' | sed -E 's/.*"tag_name": *"(docker-)?v?([^"]+)".*/\2/'
}

compare_latest() { # name have latest
  local name=$1 have=$2 latest=$3
  if [[ -z "$latest" ]]; then
    (( OFFLINE )) || info "$name: couldn't look up the latest release (offline?)"
  elif version_lt "$have" "$latest"; then
    warn "$name $have — newer release available: $latest"
    hint "not required; update when convenient"
  else
    ok "$name $have is the latest release"
  fi
}

# ---------------------------------------------------------------------------
section "Environment"
if grep -qi microsoft /proc/version 2>/dev/null; then ok "WSL detected ($(uname -r))"; else info "not WSL ($(uname -s))"; fi

# ---------------------------------------------------------------------------
section "Docker"
if ! command -v docker >/dev/null; then
  fail "docker command not found"
  hint "install Docker Engine: https://docs.docker.com/engine/install/ubuntu/"
  hint "or Docker Desktop with WSL integration enabled for this distro"
else
  client=$(docker version --format '{{.Client.Version}}' 2>/dev/null)
  ok "docker CLI installed: ${client:-unknown} ($(command -v docker))"

  if ! timeout 10 docker info >/dev/null 2>&1; then
    fail "can't talk to the Docker daemon"
    sock=/var/run/docker.sock
    if [[ -S $sock && ! -w $sock ]]; then
      hint "no permission on $sock: sudo usermod -aG docker \$USER, then open a new terminal"
    else
      hint "start it: sudo service docker start   (or launch Docker Desktop)"
    fi
  else
    engine=$(docker info --format '{{.ServerVersion}}' 2>/dev/null)
    os=$(docker info --format '{{.OperatingSystem}}' 2>/dev/null)
    ok "daemon running: engine $engine on $os"
    if [[ "$os" == *"Docker Desktop"* ]]; then
      info "engine type: Docker Desktop (WSL integration)"
    else
      info "engine type: native Docker Engine inside this distro"
      if id -nG | tr ' ' '\n' | grep -qx docker; then ok "user is in the docker group (no sudo needed)"
      else warn "user isn't in the docker group"; hint "sudo usermod -aG docker \$USER"; fi
    fi

    if version_lt "$engine" "$MIN_ENGINE"; then
      fail "engine $engine is older than the minimum $MIN_ENGINE"
      hint "upgrade Docker Engine"
    else
      ok "engine $engine meets minimum $MIN_ENGINE"
    fi
    compare_latest "Docker Engine" "$engine" "$(latest_release moby/moby)"

    root=$(docker info --format '{{.DockerRootDir}}' 2>/dev/null)
    if [[ -n "$root" ]]; then
      free_gb=$(df -BG --output=avail "$root" 2>/dev/null | tail -1 | tr -dc '0-9')
      if [[ -z "$free_gb" ]]; then info "couldn't read free space for $root"
      elif (( free_gb < 2 )); then warn "only ${free_gb}G free for Docker ($root)"
      else ok "${free_gb}G free for Docker images"; fi
    fi
  fi

  # Compose: not needed by `make dev` today, but checked so future services just work
  if compose=$(docker compose version --short 2>/dev/null); then
    compose=${compose#v}
    ok "docker compose plugin: $compose"
    compare_latest "Docker Compose" "$compose" "$(latest_release docker/compose)"
  else
    warn "docker compose plugin not found (not needed yet)"
    hint "sudo apt install docker-compose-plugin"
  fi
  if command -v docker-compose >/dev/null && docker-compose version 2>/dev/null | grep -q 'version 1\.'; then
    warn "old standalone docker-compose v1 at $(command -v docker-compose); use 'docker compose' instead"
    hint "safe to remove if nothing still calls it: sudo rm $(command -v docker-compose)"
  fi

  if docker buildx version >/dev/null 2>&1; then ok "buildx available: $(docker buildx version | awk '{print $2}')"
  else warn "buildx plugin missing (classic builder will be used)"; hint "sudo apt install docker-buildx-plugin"; fi

  if (( fails == 0 )); then
    if docker image inspect "$IMAGE" >/dev/null 2>&1; then
      if out=$(docker run --rm "$IMAGE" lua5.1 -v 2>&1); then ok "lint image $IMAGE runs: $out"
      else fail "lint image $IMAGE exists but won't run"; hint "make image"; fi
    else
      info "lint image $IMAGE not built yet — first 'make dev' builds it (~40s)"
    fi
  fi
fi

# ---------------------------------------------------------------------------
section "Rest of the make dev loop"
for tool in make rsync; do
  if command -v $tool >/dev/null; then ok "$tool installed"
  else fail "$tool not found"; hint "sudo apt install $tool"; fi
done
addons="$WOW_ROOT/$WOW_FLAVOR/Interface/AddOns"
if [[ -d "$addons" ]]; then ok "WoW AddOns folder found ($WOW_FLAVOR)"
elif [[ -d "$WOW_ROOT/$WOW_FLAVOR" ]]; then warn "$WOW_FLAVOR exists but has no Interface/AddOns yet (deploy will create it)"
else fail "WoW install not found: $WOW_ROOT/$WOW_FLAVOR"; hint "set WOW_ROOT / WOW_FLAVOR, e.g. make dev WOW_FLAVOR=_retail_"; fi

# ---------------------------------------------------------------------------
echo
if (( fails > 0 )); then
  printf "${R}${B}Not ready:${N} %d problem(s), %d warning(s). Fix the FAIL lines above.\n" "$fails" "$warns"
  exit 1
elif (( warns > 0 )); then
  printf "${Y}${B}Ready, with %d warning(s).${N} 'make dev' will work.\n" "$warns"
else
  printf "${G}${B}All good.${N} Run 'make dev'.\n"
fi
