# Ejemplos de conformidad · Intercambio 0.3.0

La matriz `tests/fixtures/publish-found-030.json` separa el esquema general
Draft 2020-12 de las reglas de publicación seleccionadas de
[POST /meidam/v1/cases](../dist/exchange/0.3.0/README.md#post-meidamv1cases--publicar-un-caso-encontrado).
Los datos son sintéticos, los enlaces no se consultan y el reloj UTC es fijo
para reproducir los límites de 60 y 61 días. Es un diagnóstico, no un validador
de admisión completo: no verifica el permiso, si una foto es pública, ni
ejecuta la API, persiste casos o prueba los efectos de `dry_run`.

Desde la raíz, con Python y `jsonschema` 4.x (formato activo):

    python -B -m unittest discover -s tests -p test_publish_found_profile.py

Para contrastar la parte estructural con Ajv 8.17.1 y ajv-formats 3.0.1
instalados en un directorio de pruebas separado:

    MEIDAM_TEST_DEPS=/ruta/a/dependencias node tests/validate-publish-structure.mjs

Los perfiles concretos no son nuevos requisitos del esquema general y
estas pruebas no cambian ningún archivo de distribución.
