#!/usr/bin/env bash
# Checks the repository before a merge or a release:
#   1. every version file is valid JSON and named after its own version;
#   2. every exchange version targets an existing data version;
#   3. every version has its rendered files in dist/, and nothing else is there;
#   4. no source or rendered file present in a release tag was edited or removed.
# Needs bash, jq and git (with tags fetched). Run from the repository root.
set -euo pipefail
shopt -s nullglob

fail=0
error() { echo "::error::$*"; fail=1; }
# jq parses a stream by default, but each specification file is one JSON object.
single_json_object() { jq -e -s 'length == 1 and (.[0] | type == "object")' "$1" >/dev/null 2>&1; }

# Only inspect ordinary source files. In particular, do not open special
# entries via jq or traverse a symlinked source root.
for root in standard exchange; do
    if [[ ! -d "$root" || -L "$root" ]]; then
        error "$root debe ser un directorio de fuentes real, sin enlaces simbólicos."
    fi
done
(( fail == 0 )) || exit 1
for file in standard/*.json exchange/*.json; do
    if [[ ! -f "$file" || -L "$file" ]]; then
        error "$file debe ser un archivo fuente regular, sin enlaces simbólicos."
    fi
done
(( fail == 0 )) || exit 1

version_pattern='\A(0|[1-9][0-9]*)[.](0|[1-9][0-9]*)[.](0|[1-9][0-9]*)\z'

data_version_from_exchange() {
    jq -er --arg pattern "$version_pattern" \
        '.data_version | strings | select(test($pattern))' "$1" 2>/dev/null
}

for file in standard/*.json exchange/*.json; do
    if ! single_json_object "$file"; then
        error "$file debe contener un único objeto JSON."
        continue
    fi

    version=$(basename "$file" .json)
    # Compare inside jq so shell newline stripping cannot normalize the value.
    jq -e --arg version "$version" --arg pattern "$version_pattern" \
        '.version | strings | (. == $version and test($pattern))' "$file" >/dev/null 2>&1 ||
        error "$file debe declarar una versión canónica X.Y.Z igual al nombre del archivo."
done

for file in exchange/*.json; do
    if ! data=$(data_version_from_exchange "$file"); then
        error "$file debe declarar data_version como una cadena X.Y.Z canónica."
        continue
    fi
    [[ -f "standard/$data.json" ]] || error "$file apunta a la versión de datos $data, que no existe."
done

expected=$(
    for file in standard/*.json; do v=$(basename "$file" .json); echo "dist/standard/$v/README.md"; echo "dist/standard/$v/pet.schema.json"; done
    for file in exchange/*.json; do v=$(basename "$file" .json); echo "dist/exchange/$v/README.md"; echo "dist/exchange/$v/openapi.json"; done
)
# The distribution is a file inventory; links and special entries were
# invisible to the regular-file list and must not enter the export.
invalid_entries=$(find dist ! -type d ! -type f -print)
if [[ -n "$invalid_entries" ]]; then
    while IFS= read -r file; do
        error "$file no es un archivo regular en dist/."
    done <<<"$invalid_entries"
fi
actual=$(find dist -type f 2>/dev/null | sort)

if [[ "$(sort <<<"$expected")" != "$actual" ]]; then
    error "dist/ no coincide con las versiones. Regeneralo con app:export-meidam-standard. Diferencias (< falta, > sobra):"
    diff <(sort <<<"$expected") <(echo "$actual") || true
fi

# All released exports select the same JSON Schema dialect. An intentional
# dialect migration also needs a checker update; keep published files intact.
schema_dialect='https://json-schema.org/draft/2020-12/schema'
for file in dist/*/*/*.json; do
    [[ -f "$file" ]] || continue
    if ! single_json_object "$file"; then
        error "$file debe contener un único objeto JSON."
        continue
    fi
    version=$(basename "$(dirname "$file")")
    if [[ "$file" == dist/standard/*/pet.schema.json ]]; then
        schema_id="https://misionmascota.org/desarrolladores/estandar/$version/pet.schema.json"
        jq -e --arg schema_id "$schema_id" '."$id" == $schema_id' "$file" >/dev/null 2>&1 ||
            error "$file no declara el identificador canónico de la versión de datos $version."
        jq -e --arg dialect "$schema_dialect" '."$schema" == $dialect' "$file" >/dev/null 2>&1 ||
            error "$file debe declarar el dialecto JSON Schema 2020-12 en \$schema."
    elif [[ "$file" == dist/exchange/*/openapi.json ]]; then
        # This exporter targets OAS 3.1. Patch releases keep the same feature set.
        jq -e --arg pattern '\A3[.]1[.](0|[1-9][0-9]*)\z' \
            '.openapi | strings | test($pattern)' "$file" >/dev/null 2>&1 ||
            error "$file debe declarar una versión OpenAPI 3.1.x canónica."
        # info.version identifies this export; jsonSchemaDialect sets the
        # default JSON Schema dialect for its Schema Objects.
        jq -e --arg dialect "$schema_dialect" '.jsonSchemaDialect == $dialect' "$file" >/dev/null 2>&1 ||
            error "$file debe declarar el dialecto JSON Schema 2020-12 en jsonSchemaDialect."
        jq -e --arg version "$version" '.info.version == $version' "$file" >/dev/null 2>&1 ||
            error "$file no declara la versión de intercambio $version en info.version."
        # Discovery is declared separately from the exchange endpoint list.
        jq -es '
            .[0] as $source | .[1].paths as $paths
            | [
                ($source.endpoints[]? | [.path, (.method | ascii_downcase)]),
                ($source.discovery.path | select(. != null) | [., "get"])
              ]
            | all(. as [$route, $verb] | ($paths[$route][$verb] | type) == "object")
        ' "exchange/$version.json" "$file" >/dev/null 2>&1 ||
            error "$file no contiene todas las operaciones de intercambio declaradas."
        # Every placeholder needs a required path parameter, at the path or operation level.
        jq -es '
            def resolve($api):
                if type == "object" and (."$ref" | type) == "string" then
                    (."$ref" | capture("\\A#/components/parameters/(?<key>[A-Za-z0-9._-]+)\\z").key) as $key
                    | $api.components.parameters[$key]
                else . end;
            .[0] as $source | .[1] as $api
            | all($source.endpoints[]?;
                .path as $route | (.method | ascii_downcase) as $verb
                | ($api.paths[$route].parameters // []) as $shared
                | ($api.paths[$route][$verb].parameters // []) as $operation
                | all($route | scan("\\{([^{}]+)\\}") | .[0];
                    . as $name
                    | [($shared[], $operation[]) | resolve($api)
                           | select(.in == "path" and .name == $name)] | last
                    | .required == true))
        ' "exchange/$version.json" "$file" >/dev/null 2>&1 ||
            error "$file no declara todos los parámetros de ruta obligatorios de OpenAPI."
        if data_version=$(data_version_from_exchange "exchange/$version.json"); then
            schema_ref="https://misionmascota.org/desarrolladores/estandar/$data_version/pet.schema.json"
            jq -e --arg schema_ref "$schema_ref" '.components.schemas.Document."$ref" == $schema_ref' "$file" >/dev/null 2>&1 ||
                error "$file no referencia el esquema de datos $data_version en Document."
        fi
    fi
done

for tag in $(git tag --list 'v*'); do
    for file in $(git ls-tree -r --name-only "$tag" -- standard exchange dist); do
        if [[ ! -f "$file" ]]; then
            error "$file estaba publicado en $tag y se borró. Una versión publicada no se retira."
        elif ! git diff --no-ext-diff --quiet "$tag" -- "$file"; then
            error "$file estaba publicado en $tag y cambió. Publicá los cambios como una versión nueva."
        fi
    done
done

if [[ $fail -ne 0 ]]; then
    exit 1
fi

echo "OK: $(find standard -name "*.json" | wc -l) versiones de datos, $(find exchange -name "*.json" | wc -l) del protocolo."
