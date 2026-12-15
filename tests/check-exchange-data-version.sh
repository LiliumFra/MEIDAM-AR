#!/usr/bin/env bash
# Verifica el identificador de la versión de datos, antes de resolver el esquema.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
mkdir -p standard exchange dist/standard/0.4.0 dist/exchange/0.4.1
printf '{"version":"0.4.0"}\n' > standard/0.4.0.json
printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"https://misionmascota.org/desarrolladores/estandar/0.4.0/pet.schema.json"}\n' > dist/standard/0.4.0/pet.schema.json
printf '# Fixture\n' > dist/standard/0.4.0/README.md
printf '# Fixture\n' > dist/exchange/0.4.1/README.md
printf '{"openapi":"3.1.0","jsonSchemaDialect":"https://json-schema.org/draft/2020-12/schema","info":{"version":"0.4.1"},"components":{"schemas":{"Document":{"$ref":"https://misionmascota.org/desarrolladores/estandar/0.4.0/pet.schema.json"}}}}\n' > dist/exchange/0.4.1/openapi.json
write_exchange() { jq -n --argjson value "$1" '{version: "0.4.1", data_version: $value}' > exchange/0.4.1.json; }
check() { bash "$root/scripts/check.sh"; }

write_exchange '"0.4.0"'
check >/dev/null
for bad in '"0.4.0\n"' '" 0.4.0"' '"0.04.0"' '"0.4.0-rc.1"' 0.4 '["0.4.0"]' null; do
    write_exchange "$bad"
    if out=$(check 2>&1); then
        printf 'ERROR: se aceptó una data_version no canónica: %s\n' "$bad" >&2
        exit 1
    fi
    [[ "$out" == *'exchange/0.4.1.json debe declarar data_version como una cadena X.Y.Z canónica.'* ]] ||
        { echo "$out" >&2; exit 1; }
done

write_exchange '"0.4.2"'
if out=$(check 2>&1); then exit 1; fi
[[ "$out" == *'apunta a la versión de datos 0.4.2, que no existe.'* ]]
