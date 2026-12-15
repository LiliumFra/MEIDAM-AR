#!/usr/bin/env bash
# Tests the release checker, never an implementation of the wire standard.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
mkdir -p standard exchange dist/standard/0.4.0 dist/exchange/0.4.1
printf '{"version":"0.4.0"}\n' > standard/0.4.0.json
printf '{"version":"0.4.1","data_version":"0.4.0"}\n' > exchange/0.4.1.json
printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"https://misionmascota.org/desarrolladores/estandar/0.4.0/pet.schema.json"}\n' > dist/standard/0.4.0/pet.schema.json
printf '# Fixture\n' > dist/standard/0.4.0/README.md
printf '# Fixture\n' > dist/exchange/0.4.1/README.md
openapi=dist/exchange/0.4.1/openapi.json
render_openapi() {
    jq -n --arg target "$1" '{
      openapi: "3.1.0", jsonSchemaDialect: "https://json-schema.org/draft/2020-12/schema", info: {version: "0.4.1"},
      components: {schemas: {Document: { "$ref": $target }}}
    }' > "$openapi"
}
canonical=https://misionmascota.org/desarrolladores/estandar/0.4.0/pet.schema.json
check() { bash "$root/scripts/check.sh"; }
# The document version is the exchange version, not the data version or OAS dialect.
render_openapi "$canonical"
check >/dev/null
for content in '{"openapi":"3.1.0","info":{"version":"0.4.0"}}' '{"info":{}}' '{"info":{"version":0.41}}'; do
    printf '%s\n' "$content" > "$openapi"
    if out=$(check 2>&1); then
        echo 'ERROR: aceptó el OpenAPI equivocado en una carpeta válida' >&2
        exit 1
    fi
    [[ "$out" == *"$openapi no declara la versión de intercambio 0.4.1 en info.version."* ]] || { echo "$out" >&2; exit 1; }
done

# Both data versions exist. A valid reference to the wrong one still breaks the contract.
mkdir -p dist/standard/0.3.0
printf '{"version":"0.3.0"}\n' > standard/0.3.0.json
printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"https://misionmascota.org/desarrolladores/estandar/0.3.0/pet.schema.json"}\n' > dist/standard/0.3.0/pet.schema.json
printf '# Fixture\n' > dist/standard/0.3.0/README.md
for target in "${canonical/0.4.0/0.3.0}" "${canonical}#fragmento" ''; do
    render_openapi "$target"
    if out=$(check 2>&1); then
        echo 'ERROR: aceptó la referencia al esquema de datos equivocado' >&2
        exit 1
    fi
    [[ "$out" == *"$openapi no referencia el esquema de datos 0.4.0 en Document."* ]] || { echo "$out" >&2; exit 1; }
done
render_openapi "$canonical"
check >/dev/null
