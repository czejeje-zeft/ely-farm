#!/bin/sh
set -eu
cd "$(dirname "$0")"
if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
  echo 'Docker Engine dan Docker Compose plugin diperlukan. Installer tidak mengubah konfigurasi VPS secara otomatis.' >&2
  echo 'Alternatif: python3 -m http.server 8080 --directory dist (tes sementara).' >&2
  exit 1
fi
[ -f dist/index.html ] || { echo 'Folder dist tidak lengkap.' >&2; exit 1; }
mkdir -p .runtime
COMMIT=$(git rev-parse HEAD 2>/dev/null || printf 'archive')
STAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)
printf '{"service":"ely-farm","commit":"%s","deployedAt":"%s"}\n' "$COMMIT" "$STAMP" > .runtime/version.json.tmp
mv .runtime/version.json.tmp .runtime/version.json
docker compose config --quiet
docker compose up -d --force-recreate
printf 'Ely Farm: http://%s:%s/\n' "${ELY_BIND:-127.0.0.1}" "${ELY_PORT:-8080}"
printf 'Health: /healthz | version: /version.json\n'
docker compose ps
