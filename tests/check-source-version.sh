#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fixture() {
    local dir="$1" version="$2" exchange="$3"
    mkdir -p "$dir"/{standard,exchange,"dist/standard/$version","dist/exchange/$exchange"}
    pushd "$dir" >/dev/null
    git init -q
    printf '{"version":"%s"}\n' "$version" > "standard/$version.json"
    printf '{"version":"%s","data_version":"%s"}\n' "$exchange" "$version" > "exchange/$exchange.json"
    printf '# Fixture\n' > "dist/standard/$version/README.md"
    printf '# Fixture\n' > "dist/exchange/$exchange/README.md"
    local id="https://misionmascota.org/desarrolladores/estandar/$version/pet.schema.json"
    printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"%s"}\n' "$id" > "dist/standard/$version/pet.schema.json"
    jq -n --arg version "$exchange" --arg id "$id" '{openapi:"3.1.0",jsonSchemaDialect:"https://json-schema.org/draft/2020-12/schema",info:{version:$version},components:{schemas:{Document:{"$ref":$id}}}}' > "dist/exchange/$exchange/openapi.json"
    popd >/dev/null
}

check() { ( cd "$1" && bash "$root/scripts/check.sh" ); }
reject() {
    local dir="$1" file="$2" out
    if out=$(check "$dir" 2>&1); then
        echo "ERROR: aceptó una versión de origen no canónica en $file" >&2
        exit 1
    fi
    [[ "$out" == *"$file debe declarar una versión canónica X.Y.Z igual al nombre del archivo."* ]] || { echo "$out" >&2; exit 1; }
}

fixture "$tmp/ok" 12.3.0 12.4.0
check "$tmp/ok" >/dev/null
for kind in standard exchange; do
    version=12.3.0
    [[ "$kind" != exchange ]] || version=12.4.0
    file="$kind/$version.json"
    cp "$tmp/ok/$file" "$tmp/original.json"
    for bad in '"99.4.0"' '" 12.4.0"' 1240 null '["12.4.0"]'; do
        jq --argjson v "$bad" '.version = $v' "$tmp/original.json" > "$tmp/ok/$file"
        reject "$tmp/ok" "$file"
    done
    jq --arg v "$version" '.version = ($v + "\n")' "$tmp/original.json" > "$tmp/ok/$file"
    reject "$tmp/ok" "$file"
    cp "$tmp/original.json" "$tmp/ok/$file"
done
fixture "$tmp/padded" 12.3.0 012.4.0
reject "$tmp/padded" exchange/012.4.0.json
