#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
mkdir -p standard exchange dist/standard/0.4.0 dist/exchange/0.4.0
printf '{"version":"0.4.0"}\n' > standard/0.4.0.json
printf '{"version":"0.4.0","data_version":"0.4.0"}\n' > exchange/0.4.0.json
printf '# Fixture\n' > dist/standard/0.4.0/README.md
printf '# Fixture\n' > dist/exchange/0.4.0/README.md
schema='https://misionmascota.org/desarrolladores/estandar/0.4.0/pet.schema.json'
dialect='https://json-schema.org/draft/2020-12/schema'
jq -n --arg id "$schema" --arg dialect "$dialect" '{"$id":$id,"$schema":$dialect}' > dist/standard/0.4.0/pet.schema.json
jq -n --arg id "$schema" --arg dialect "$dialect" '{openapi:"3.1.0",info:{version:"0.4.0"},jsonSchemaDialect:$dialect,components:{schemas:{Document:{"$ref":$id}}}}' > dist/exchange/0.4.0/openapi.json
check() { timeout 5 bash "$root/scripts/check.sh"; }
reject() {
    local message=$1 out
    if out=$(check 2>&1); then
        echo "ERROR: aceptó una fuente no regular: $message" >&2
        return 1
    fi
    [[ "$out" == *"$message"* ]] || { echo "$out" >&2; return 1; }
}
check >/dev/null
for file in standard/0.4.0.json exchange/0.4.0.json; do
    mv "$file" source.saved
    ln -s ../source.saved "$file"
    reject "$file debe ser un archivo fuente regular, sin enlaces simbólicos."
    rm "$file"
    mkfifo "$file"
    reject "$file debe ser un archivo fuente regular, sin enlaces simbólicos."
    rm "$file"
    mkdir "$file"
    reject "$file debe ser un archivo fuente regular, sin enlaces simbólicos."
    rmdir "$file"
    mv source.saved "$file"
done
for dir in standard exchange; do
    mv "$dir" real-sources
    ln -s real-sources "$dir"
    reject "$dir debe ser un directorio de fuentes real, sin enlaces simbólicos."
    rm "$dir"
    mv real-sources "$dir"
done
check >/dev/null
