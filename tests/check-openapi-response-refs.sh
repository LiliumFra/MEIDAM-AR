#!/usr/bin/env bash
# Direct operation response refs must name objects in components.responses.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
cp -R "$root"/{standard,exchange,dist} .
file=dist/exchange/0.3.0/openapi.json
cp "$file" baseline.json

reject() {
    local ref=$1 expected=$2 output
    jq --argjson ref "$ref" '.paths["/cases"].post.responses["202"]={"$ref":$ref}' baseline.json > "$file"
    if output=$(bash "$root/scripts/check.sh" 2>&1); then
        echo "ERROR: se aceptó una referencia de respuesta inválida: $ref" >&2; exit 1
    fi
    [[ "$output" == *"POST /cases: respuesta 202: $expected"* ]] || { echo "$output" >&2; exit 1; }
}
reject '"#/components/responses/Absent"' 'no existe un objeto de respuesta en #/components/responses/Absent'
reject '12' '$ref debe ser una cadena'
jq '.components.responses.Declared="no es un objeto"' baseline.json > tmp.json
mv tmp.json baseline.json
reject '"#/components/responses/Declared"' 'no existe un objeto de respuesta en #/components/responses/Declared'

jq '.components.responses["Accepted.v1"]={description:"Aceptado"} |
    .paths["/cases"].post.responses["202"]={"$ref":"#/components/responses/Accepted.v1"} |
    .paths["/cases"].post.responses.default={"$ref":"https://example.invalid/responses.json#/default"} |
    .paths["/cases"].post.responses["x-note"]={"$ref":42}' baseline.json > "$file"
bash "$root/scripts/check.sh" >/dev/null
echo "OK: referencias directas de respuestas; externas y extensiones quedan fuera de alcance."
