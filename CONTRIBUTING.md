# Contribuir a MEIDAM-AR

## Proponer un cambio

Abrí un issue describiendo el problema o el caso de uso antes de mandar un PR. Las discusiones sobre el alcance de una versión se hacen ahí.

## Reglas de versionado

- Una versión publicada (presente en cualquier tag `v*`) **no se edita ni se borra**. La CI lo impide.
- Un cambio se publica como un archivo nuevo, `standard/{versión}.json` o `exchange/{versión}.json`, copiando la versión anterior:
  - **menor** (0.3.0 → 0.4.0): solo agrega campos, valores o estructuras;
  - **mayor** (1.x → 2.0.0): renombra, quita o cambia el significado de algo.
- Cada archivo nuevo suma su entrada al principio de `changelog`.
- Para que el cambio se pueda revisar, el PR de una versión nueva lleva dos commits: primero la copia sin tocar de la versión anterior (fuente y `dist/`), después los cambios. Así el segundo commit muestra solo lo que cambia. Además, la CI deja en el resumen del job la diferencia con la versión anterior (`scripts/diff-versions.sh`, que también se puede correr en local).
- Una versión de intercambio declara en `data_version` la versión de datos que transporta, y esa versión tiene que existir.

## `dist/` es generado

Los archivos de `dist/` (Markdown, JSON Schema y OpenAPI) los genera la implementación de referencia, [Misión Mascota](https://misionmascota.org), y no se editan a mano. Con un checkout de este repositorio dentro del proyecto:

```bash
MEIDAM_PATH=/var/www/html/.meidam-ar ./vendor/bin/sail artisan app:export-meidam-standard
```

Si mandás un PR sin regenerar `dist/`, las personas que mantienen el estándar lo regeneran antes de mergear. `scripts/check.sh` verifica que cada versión tenga sus archivos.

## Publicar una release (mantenedores)

1. Mergear a `main` con la CI en verde.
2. `git tag v0.X.0 && git push --tags`. El workflow `Release` vuelve a verificar y publica la release con el zip.
3. En las implementaciones que dependen del paquete: `composer update protocolo-mascotas-argentina/meidam-ar`.
