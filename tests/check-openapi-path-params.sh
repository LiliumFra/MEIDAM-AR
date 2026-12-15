#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
mkdir -p standard exchange dist/standard/0.3.0 dist/exchange/0.3.0
cp "$root"/standard/0.3.0.json standard/
cp "$root"/exchange/0.3.0.json exchange/
cp "$root"/dist/standard/0.3.0/* dist/standard/0.3.0/
cp "$root"/dist/exchange/0.3.0/* dist/exchange/0.3.0/
file=dist/exchange/0.3.0/openapi.json
cp "$file" original.json
check() { bash "$root/scripts/check.sh"; }
mutate() { jq "$1" original.json > "$file"; }
reject() {
    local out
    mutate "$1"
    if out=$(check 2>&1); then
        echo "ERROR: se aceptó un parámetro de ruta incompatible ($1)" >&2
        exit 1
    fi
    [[ "$out" == *"parámetros de ruta obligatorios de OpenAPI."* ]] || { echo "$out" >&2; exit 1; }
}
check >/dev/null
reject 'del(.paths["/cases/{id}"].get.parameters)'
reject '.paths["/cases/inbound/{id}"].delete.parameters[0].required = false'
reject '.paths["/cases/{id}/media"].get.parameters[0].in = "query"'
reject '.paths["/cases/{id}/media"].get.parameters[0].name = "caseId"'
mutate '.paths["/cases/{id}"] |= (.parameters = .get.parameters | del(.get.parameters))'
check >/dev/null
mutate '.components.parameters.CaseId = .paths["/cases/{id}"].get.parameters[0] | .paths["/cases/{id}"].get.parameters = [{"$ref":"#/components/parameters/CaseId"}]'
check >/dev/null
