#!/usr/bin/env bash
# Checks the repository before a merge or a release:
#   1. JSON files contain one object; version files match their own names;
#   2. every exchange version targets an existing data version;
#   3. every version has its rendered files in dist/, and nothing else is there;
#   4. no source or rendered file present in a release tag was edited or removed.
# Needs bash, jq and git (with tags fetched). Run from the repository root.
set -euo pipefail
shopt -s nullglob

fail=0
error() { echo "::error::$*"; fail=1; }
is_json_document() { jq -es 'length == 1 and (.[0] | type == "object")' "$1" >/dev/null 2>&1; }

for file in standard/*.json exchange/*.json; do
    if ! is_json_document "$file"; then
        error "$file debe contener un único objeto JSON."
        continue
    fi

    version=$(jq -r '.version' "$file")
    [[ "$(basename "$file" .json)" == "$version" ]] || error "$file declara la versión $version."
    [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || error "$file: $version no es semver."
done

for file in exchange/*.json; do
    is_json_document "$file" || continue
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
    is_json_document "$file" || error "$file debe contener un único objeto JSON."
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
