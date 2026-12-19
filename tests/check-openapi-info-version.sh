#!/usr/bin/env bash
# Exercises a new exchange version without changing any published artifacts.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
mkdir -p standard exchange dist/standard/0.3.0 dist/exchange/0.4.0
printf '{"version":"0.3.0"}\n' > standard/0.3.0.json
printf '{"version":"0.4.0","data_version":"0.3.0"}\n' > exchange/0.4.0.json
printf '{}\n' > dist/standard/0.3.0/pet.schema.json
touch dist/standard/0.3.0/README.md dist/exchange/0.4.0/README.md
openapi=dist/exchange/0.4.0/openapi.json

printf '{"openapi":"3.1.0","info":{"version":"0.3.0"}}\n' > "$openapi"
if output=$(bash "$root/scripts/check.sh" 2>&1); then
    echo 'ERROR: se aceptó un OpenAPI de otra versión del intercambio.' >&2
    exit 1
elif [[ "$output" != *"$openapi no declara info.version 0.4.0."* ]]; then
    printf '%s\n' "$output" >&2
    exit 1
fi

printf '{"openapi":"3.1.0","info":{"version":"0.4.0"}}\n' > "$openapi"
bash "$root/scripts/check.sh"
