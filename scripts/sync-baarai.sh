#!/usr/bin/env bash
# Sync ARTEX to latest BaaRai/ARTEX while keeping the custom skills in this fork.
# Run from the repo root (D:\Programming\artex) in Git Bash:
#   bash scripts/sync-baarai.sh
set -euo pipefail

cd "$(dirname "$0")/.."

echo "[1/5] Fetch upstream (BaaRai/ARTEX) + origin (fork)..."
git fetch upstream --prune
git fetch origin --prune

echo "[2/5] Rebase our skills commit(s) onto upstream/main..."
git rebase upstream/main

echo "[3/5] Push updated main to the fork (origin)..."
git push origin main

echo "[4/5] Rebuild / refresh the Docker stack (GHCR images)..."
COMPOSE=(docker compose -f docker-compose.ghcr.yml -f docker-compose.desktop.yml)
if [ -f docker-compose.local.yml ]; then
  COMPOSE+=(-f docker-compose.local.yml)
fi
"${COMPOSE[@]}" pull || true
"${COMPOSE[@]}" up -d
"${COMPOSE[@]}" --profile build-only pull || true

echo "[5/5] Make sure the skills volume has the repo skills (incl. custom ones)..."
sleep 3
"${COMPOSE[@]}" cp ./skills/. artex:/app/skills
echo "Done. Skills in container: $("${COMPOSE[@]}" exec -T artex sh -c 'ls /app/skills | wc -l' 2>/dev/null || echo '?')"
