#!/usr/bin/env bash
# Exercises the repository's format check, not an implementation of the protocol.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cd "$dir"
git init -q
mkdir -p standard exchange dist/standard/0.3.0 dist/exchange/0.3.0
printf '{"version":"0.3.0"}\n' > standard/0.3.0.json
printf '{"version":"0.3.0","data_version":"0.3.0"}\n' > exchange/0.3.0.json
a=dist/standard/0.3.0/pet.schema.json
b=dist/exchange/0.3.0/openapi.json
printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"https://misionmascota.org/desarrolladores/estandar/0.3.0/pet.schema.json"}\n' > "$a"
printf '{"openapi":"3.1.0","jsonSchemaDialect":"https://json-schema.org/draft/2020-12/schema","info":{"version":"0.3.0"},"components":{"schemas":{"Document":{"$ref":"https://misionmascota.org/desarrolladores/estandar/0.3.0/pet.schema.json"}}}}\n' > "$b"
printf '# Fixture\n' > dist/standard/0.3.0/README.md
printf '# Fixture\n' > dist/exchange/0.3.0/README.md
check() { bash "$root/scripts/check.sh"; }
check >/dev/null
for f in "$a" "$b"; do
    for content in '' $'{}\n{}' '[]' 'null' '{'; do
        printf '%s\n' "$content" > "$f"
        if out=$(check 2>&1); then
            printf 'ERROR: aceptó un artefacto sin objeto raíz único: %s\n' "$f" >&2
            exit 1
        fi
        [[ "$out" == *"$f debe contener un único objeto JSON."* ]] || { echo "$out" >&2; exit 1; }
    done
    if [[ "$f" == "$b" ]]; then
        printf '{\n  "openapi":"3.1.0",\n  "jsonSchemaDialect":"https://json-schema.org/draft/2020-12/schema",\n  "info": {"version":"0.3.0"},\n  "components":{"schemas":{"Document":{"$ref":"https://misionmascota.org/desarrolladores/estandar/0.3.0/pet.schema.json"}}}\n}\n' > "$f"
    else
        printf '{\n  "$schema":"https://json-schema.org/draft/2020-12/schema",\n  "$id":"https://misionmascota.org/desarrolladores/estandar/0.3.0/pet.schema.json",\n  "title": "Objeto único"\n}\n' > "$f"
    fi
    check >/dev/null
done
printf '{}\n{}\n' >> standard/0.3.0.json
if out=$(check 2>&1); then exit 1; fi
[[ "$out" == *"standard/0.3.0.json debe contener un único objeto JSON."* ]]
