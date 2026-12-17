#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
mkdir -p standard exchange dist/standard/0.4.0 dist/exchange/0.4.0
printf '{"version":"0.4.0"}\n' > standard/0.4.0.json
printf '{"version":"0.4.0","data_version":"0.4.0"}\n' > exchange/0.4.0.json
printf '# Nuevo\n' > dist/standard/0.4.0/README.md
printf '# Nuevo\n' > dist/exchange/0.4.0/README.md
schema=dist/standard/0.4.0/pet.schema.json
openapi=dist/exchange/0.4.0/openapi.json
printf '{}\n' > "$schema"
printf '{}\n' > "$openapi"

check() { bash "$root/scripts/check.sh"; }
check >/dev/null
failed=0
for file in "$schema" "$openapi"; do
    for contents in '' '[]' '{} {}'; do
        printf '%s\n' "$contents" > "$file"
        if result=$(check 2>&1); then
            printf 'ERROR: %s aceptó %q como documento\n' "$file" "$contents" >&2
            failed=1
        elif [[ "$result" != *"$file debe contener un único objeto JSON."* ]]; then
            printf 'ERROR: diagnóstico inesperado para %s: %s\n' "$file" "$result" >&2
            failed=1
        fi
    done
    printf '{}\n' > "$file"
done
# A concatenated exchange file should fail cleanly and name the source.
file=exchange/0.4.0.json
printf '{"version":"0.4.0","data_version":"0.4.0"} {}\n' > "$file"
if result=$(check 2>&1); then
    printf 'ERROR: %s aceptó dos objetos como documento\n' "$file" >&2
    failed=1
elif [[ "$result" != *"$file debe contener un único objeto JSON."* ]]; then
    printf 'ERROR: diagnóstico inesperado para %s: %s\n' "$file" "$result" >&2
    failed=1
fi
exit "$failed"
