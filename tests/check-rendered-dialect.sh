#!/usr/bin/env bash
# Checks metadata of generated files, not a wire implementation.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
mkdir -p standard exchange dist/standard/0.4.0 dist/exchange/0.4.1
printf '{"version":"0.4.0"}\n' > standard/0.4.0.json
printf '{"version":"0.4.1","data_version":"0.4.0"}\n' > exchange/0.4.1.json
printf '# Fixture\n' > dist/standard/0.4.0/README.md
printf '# Fixture\n' > dist/exchange/0.4.1/README.md

schema=dist/standard/0.4.0/pet.schema.json
openapi=dist/exchange/0.4.1/openapi.json
schema_id=https://misionmascota.org/desarrolladores/estandar/0.4.0/pet.schema.json
dialect=https://json-schema.org/draft/2020-12/schema
jq -n --arg id "$schema_id" --arg dialect "$dialect" '{"$id":$id,"$schema":$dialect}' > "$schema"
jq -n --arg id "$schema_id" --arg dialect "$dialect" '{
    openapi:"3.1.0",info:{version:"0.4.1"},jsonSchemaDialect:$dialect,
    components:{schemas:{Document:{"$ref":$id}}}
}' > "$openapi"

check() { bash "$root/scripts/check.sh"; }
check >/dev/null
reject_mutation() {
    local file=$1 filter=$2 field=$3 out
    cp "$file" original.json
    jq "$filter" original.json > "$file"
    if out=$(check 2>&1); then
        echo "ERROR: aceptó un dialecto incorrecto en $file ($field)" >&2
        exit 1
    fi
    [[ "$out" == *"$file debe declarar el dialecto JSON Schema 2020-12 en $field."* ]] ||
        { echo "$out" >&2; exit 1; }
    mv original.json "$file"
}
reject_mutation "$schema" '."$schema" = "http://json-schema.org/draft-07/schema#"' '$schema'
reject_mutation "$schema" 'del(."$schema")' '$schema'
reject_mutation "$schema" '."$schema" = false' '$schema'
reject_mutation "$openapi" '.jsonSchemaDialect = "https://spec.openapis.org/oas/3.1/dialect/base"' jsonSchemaDialect
reject_mutation "$openapi" 'del(.jsonSchemaDialect)' jsonSchemaDialect
reject_mutation "$openapi" '.jsonSchemaDialect = null' jsonSchemaDialect
check >/dev/null
