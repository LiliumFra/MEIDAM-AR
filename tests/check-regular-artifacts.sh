#!/usr/bin/env bash
# The distribution tree must contain ordinary files at its expected paths.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cd "$dir"
git init -q
mkdir -p standard exchange dist/standard/0.3.0 dist/exchange/0.3.0
printf '{"version":"0.3.0"}\n' > standard/0.3.0.json
printf '{"version":"0.3.0","data_version":"0.3.0"}\n' > exchange/0.3.0.json
printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"https://misionmascota.org/desarrolladores/estandar/0.3.0/pet.schema.json"}\n' > dist/standard/0.3.0/pet.schema.json
printf '{"openapi":"3.1.0","jsonSchemaDialect":"https://json-schema.org/draft/2020-12/schema","info":{"version":"0.3.0"},"components":{"schemas":{"Document":{"$ref":"https://misionmascota.org/desarrolladores/estandar/0.3.0/pet.schema.json"}}}}\n' > dist/exchange/0.3.0/openapi.json
printf '# Fixture\n' > dist/standard/0.3.0/README.md
printf '# Fixture\n' > dist/exchange/0.3.0/README.md
check() { bash "$root/scripts/check.sh"; }
reject_entry() {
    local path="$1" out
    if out=$(check 2>&1); then
        printf 'ERROR: aceptó una entrada no regular en dist/: %s\n' "$path" >&2
        return 1
    fi
    [[ "$out" == *"$path no es un archivo regular en dist/."* ]] || { echo "$out" >&2; return 1; }
}
check >/dev/null
extra=dist/standard/0.3.0/copia.json
ln -s pet.schema.json "$extra"
reject_entry "$extra"
rm "$extra"
ln -s no-existe "$extra"
reject_entry "$extra"
rm "$extra"
mkfifo "$extra"
reject_entry "$extra"
rm "$extra"
check >/dev/null
