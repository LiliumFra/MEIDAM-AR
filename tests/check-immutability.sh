#!/usr/bin/env bash
# Runs against a disposable local Git repository; no network or credentials.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
mkdir -p standard exchange dist/standard/0.3.0 dist/exchange/0.3.0
printf '{"version":"0.3.0"}\n' > standard/0.3.0.json
printf '{"version":"0.3.0","data_version":"0.3.0"}\n' > exchange/0.3.0.json
printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"https://misionmascota.org/desarrolladores/estandar/0.3.0/pet.schema.json"}\n' > dist/standard/0.3.0/pet.schema.json
printf '{"openapi":"3.1.0","jsonSchemaDialect":"https://json-schema.org/draft/2020-12/schema","info":{"version":"0.3.0"},"components":{"schemas":{"Document":{"$ref":"https://misionmascota.org/desarrolladores/estandar/0.3.0/pet.schema.json"}}}}\n' > dist/exchange/0.3.0/openapi.json
printf '# Publicado\n' > dist/standard/0.3.0/README.md
printf '# Publicado\n' > dist/exchange/0.3.0/README.md
git add .
git -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm release
git tag v0.3.0
check() { bash "$root/scripts/check.sh"; }
check >/dev/null
failed=0
for f in dist/standard/0.3.0/README.md dist/exchange/0.3.0/README.md dist/standard/0.3.0/pet.schema.json dist/exchange/0.3.0/openapi.json; do
    case "$f" in
        */openapi.json) printf '{"openapi":"3.1.0","jsonSchemaDialect":"https://json-schema.org/draft/2020-12/schema","info":{"version":"0.3.0","title":"Cambio válido"},"components":{"schemas":{"Document":{"$ref":"https://misionmascota.org/desarrolladores/estandar/0.3.0/pet.schema.json"}}}}\n' > "$f";;
        *.json) printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"https://misionmascota.org/desarrolladores/estandar/0.3.0/pet.schema.json","title":"Cambio válido"}\n' > "$f";;
        *) printf '# Cambiado\n' > "$f";;
    esac
    if result=$(check 2>&1); then
        printf 'ERROR: un artefacto publicado se pudo editar: %s\n' "$f" >&2
        failed=1
    elif [[ "$result" != *"$f estaba publicado en v0.3.0 y cambió."* ]]; then
        printf 'ERROR: diagnóstico inesperado para %s: %s\n' "$f" "$result" >&2
        failed=1
    fi
    git restore -- "$f"
done
printf '{"version":"0.3.0","changed":true}\n' > standard/0.3.0.json
if check >/dev/null; then echo 'ERROR: se pudo editar una fuente publicada' >&2; failed=1; fi
git restore -- standard/0.3.0.json
rm dist/exchange/0.3.0/openapi.json
if result=$(check 2>&1); then
    echo 'ERROR: se pudo borrar un artefacto publicado' >&2; failed=1
elif [[ "$result" != *"dist/exchange/0.3.0/openapi.json estaba publicado en v0.3.0 y se borró."* ]]; then
    echo 'ERROR: la eliminación no identificó el artefacto publicado' >&2; failed=1
fi
git restore -- dist/exchange/0.3.0/openapi.json
mkdir -p dist/standard/0.4.0
printf '{"version":"0.4.0"}\n' > standard/0.4.0.json
printf '{"$schema":"https://json-schema.org/draft/2020-12/schema","$id":"https://misionmascota.org/desarrolladores/estandar/0.4.0/pet.schema.json"}\n' > dist/standard/0.4.0/pet.schema.json
printf '# Nuevo, sin publicar\n' > dist/standard/0.4.0/README.md
check >/dev/null
printf '# Generado de nuevo\n' > dist/standard/0.4.0/README.md
check >/dev/null
exit "$failed"
