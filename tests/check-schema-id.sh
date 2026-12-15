#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
mkdir -p standard exchange dist/standard/{0.3.0,0.4.0}
for version in 0.3.0 0.4.0; do
    printf '{"version":"%s"}\n' "$version" > "standard/$version.json"
    printf '# Fixture\n' > "dist/standard/$version/README.md"
    printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"https://misionmascota.org/desarrolladores/estandar/%s/pet.schema.json"}\n' "$version" > "dist/standard/$version/pet.schema.json"
done
check() { bash "$root/scripts/check.sh"; }
check >/dev/null
schema=dist/standard/0.4.0/pet.schema.json
for invalid in "$(cat dist/standard/0.3.0/pet.schema.json)" '{}' '{"$id":null}' '{"$id":"../pet.schema.json"}'; do
    printf '%s\n' "$invalid" > "$schema"
    if out=$(check 2>&1); then
        echo 'ERROR: aceptó un esquema con identificador incorrecto' >&2
        exit 1
    fi
    [[ "$out" == *"$schema no declara el identificador canónico de la versión de datos 0.4.0."* ]] || { echo "$out" >&2; exit 1; }
done
