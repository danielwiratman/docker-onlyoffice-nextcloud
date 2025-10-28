#!/bin/bash

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <external-base-url> [jwt-secret]" >&2
  echo "  external-base-url example: https://cloud.example.com" >&2
  exit 1
fi

BASE_URL="${1%/}"
JWT_SECRET="${2:-${ONLYOFFICE_JWT_SECRET:-secret}}"

# Extract hostname (and optional port) from the provided URL.
HOST_WITH_PORT="${BASE_URL#http://}"
HOST_WITH_PORT="${HOST_WITH_PORT#https://}"
HOST_WITH_PORT="${HOST_WITH_PORT%%/*}"

tmpfile="$(mktemp)"
trap 'rm -f "$tmpfile"' EXIT

docker exec -u www-data app-server php occ --no-warnings config:system:get trusted_domains >>"$tmpfile"

if ! grep -qxF "$HOST_WITH_PORT" "$tmpfile"; then
    TRUSTED_INDEX=$(wc -l <"$tmpfile")
    docker exec -u www-data app-server php occ --no-warnings config:system:set trusted_domains "$TRUSTED_INDEX" --value="$HOST_WITH_PORT"
fi

docker exec -u www-data app-server php occ --no-warnings app:install onlyoffice

docker exec -u www-data app-server php occ --no-warnings config:system:set onlyoffice DocumentServerUrl --value="/ds-vpath/"
docker exec -u www-data app-server php occ --no-warnings config:system:set onlyoffice DocumentServerInternalUrl --value="http://onlyoffice-document-server/"
docker exec -u www-data app-server php occ --no-warnings config:system:set onlyoffice StorageUrl --value="${BASE_URL}/"
docker exec -u www-data app-server php occ --no-warnings config:system:set onlyoffice jwt_secret --value="$JWT_SECRET"
