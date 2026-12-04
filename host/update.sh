#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
git pull --ff-only --quiet || echo "git pull failed; deploying current checkout" >&2
docker compose pull --quiet
docker compose up -d --remove-orphans
docker image prune -f >/dev/null
