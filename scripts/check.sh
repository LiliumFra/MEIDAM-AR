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

for file in standard/*.json exchange/*.json; do
    if ! jq empty "$file" 2>/dev/null; then
        error "$file no es JSON válido."
        continue
    fi

    version=$(jq -r '.version' "$file")
    [[ "$(basename "$file" .json)" == "$version" ]] || error "$file declara la versión $version."
    [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || error "$file: $version no es semver."
done

for file in exchange/*.json; do
    data=$(jq -r '.data_version' "$file")
    [[ -f "standard/$data.json" ]] || error "$file apunta a la versión de datos $data, que no existe."
done

expected=$(
    for file in standard/*.json; do v=$(basename "$file" .json); echo "dist/standard/$v/README.md"; echo "dist/standard/$v/pet.schema.json"; done
    for file in exchange/*.json; do v=$(basename "$file" .json); echo "dist/exchange/$v/README.md"; echo "dist/exchange/$v/openapi.json"; done
)
actual=$(find dist -type f 2>/dev/null | sort)

if [[ "$(sort <<<"$expected")" != "$actual" ]]; then
    error "dist/ no coincide con las versiones. Regeneralo con app:export-meidam-standard. Diferencias (< falta, > sobra):"
    diff <(sort <<<"$expected") <(echo "$actual") || true
fi

for file in dist/*/*/*.json; do
    [[ -f "$file" ]] || continue
    jq empty "$file" 2>/dev/null || error "$file no es JSON válido."
done

# The OpenAPI document identifies the exchange version, not the data version.
for file in exchange/*.json; do
    version=$(basename "$file" .json)
    openapi="dist/exchange/$version/openapi.json"
    [[ -f "$openapi" ]] || continue
    jq -e -s --arg version "$version" 'length > 0 and all(.[]; .info.version == $version)' "$openapi" >/dev/null 2>&1 ||
        error "$openapi no declara info.version $version."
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
