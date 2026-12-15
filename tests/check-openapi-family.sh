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
jq '.openapi = "3.1.2"' original.json > "$file"
check >/dev/null

reject_mutation() {
    local filter=$1 out
    jq "$filter" original.json > "$file"
    if out=$(check 2>&1); then
        echo "ERROR: aceptó una versión OpenAPI inválida ($filter)" >&2
        exit 1
    fi
    [[ "$out" == *"$file debe declarar una versión OpenAPI 3.1.x canónica."* ]] ||
        { echo "$out" >&2; exit 1; }
}
reject_mutation '.openapi = "3.0.3"'
reject_mutation '.openapi = "3.2.0"'
reject_mutation 'del(.openapi)'
reject_mutation '.openapi = 3.1'
reject_mutation '.openapi = "3.1.01"'
reject_mutation '.openapi = "3.1.0\n"'
reject_mutation '.openapi = "3.1.0-rc.1"'
