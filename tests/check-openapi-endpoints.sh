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
check >/dev/null
reject_mutation() {
    local filter=$1 out
    jq "$filter" original.json > "$file"
    if out=$(check 2>&1); then
        echo "ERROR: aceptó un OpenAPI con operaciones faltantes ($filter)" >&2
        exit 1
    fi
    [[ "$out" == *"$file no contiene todas las operaciones de intercambio declaradas."* ]] ||
        { echo "$out" >&2; exit 1; }
}
reject_mutation 'del(.paths["/changes"].get)'
reject_mutation 'del(.paths["/cases"].post)'
reject_mutation '.paths["/cases/inbound/{id}"].delete = null'
reject_mutation '.paths["/matches"].post = false'
reject_mutation 'del(.paths["/.well-known/meidam.json"])'
jq '.paths["/changes"]["x-ci-note"] = "not an operation"' original.json > "$file"
check >/dev/null
