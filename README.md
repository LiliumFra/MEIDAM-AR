# MEIDAM-AR

**Modelo Estándar de Intercambio de Datos Abiertos de Mascotas de Argentina.**

MEIDAM-AR define un lenguaje formal y uniforme para describir mascotas y sus casos (pérdidas, hallazgos y avistamientos), de modo que cualquier sistema pueda producir, intercambiar y procesar estos datos sin ambigüedad. **MEIDAM-AR Intercambio** es el protocolo para que dos plataformas compartan esos casos entre sí.

> Estado: **borrador**. Puede cambiar antes de la versión 1.0.0.

## Versiones

| Documento | Versión | Especificación | Esquema |
|---|---|---|---|
| MEIDAM-AR (datos) | 0.3.0 | [dist/standard/0.3.0](dist/standard/0.3.0/README.md) | [pet.schema.json](dist/standard/0.3.0/pet.schema.json) |
| MEIDAM-AR (datos) | 0.2.0 | [dist/standard/0.2.0](dist/standard/0.2.0/README.md) | [pet.schema.json](dist/standard/0.2.0/pet.schema.json) |
| MEIDAM-AR (datos) | 0.1.0 | [dist/standard/0.1.0](dist/standard/0.1.0/README.md) | [pet.schema.json](dist/standard/0.1.0/pet.schema.json) |
| MEIDAM-AR Intercambio | 0.4.0 | [dist/exchange/0.4.0](dist/exchange/0.4.0/README.md) | [openapi.json](dist/exchange/0.4.0/openapi.json) |
| MEIDAM-AR Intercambio | 0.3.0 | [dist/exchange/0.3.0](dist/exchange/0.3.0/README.md) | [openapi.json](dist/exchange/0.3.0/openapi.json) |
| MEIDAM-AR Intercambio | 0.2.0 | [dist/exchange/0.2.0](dist/exchange/0.2.0/README.md) | [openapi.json](dist/exchange/0.2.0/openapi.json) |
| MEIDAM-AR Intercambio | 0.1.0 | [dist/exchange/0.1.0](dist/exchange/0.1.0/README.md) | [openapi.json](dist/exchange/0.1.0/openapi.json) |

Para probar el borrador 0.4.0, ver el [flujo de descubrimiento y su prueba de aceptación](docs/descubrimiento-de-plataformas.md).

Las direcciones canónicas, las que van en `$schema` y `$id`, están en <https://misionmascota.org/desarrolladores>. Este repositorio guarda las fuentes y es el lugar para proponer cambios.

## Contenido

```
standard/{versión}.json   fuente de cada versión de datos (congelada al publicarse)
exchange/{versión}.json   fuente de cada versión del protocolo de intercambio
dist/                     especificación en Markdown, JSON Schema y OpenAPI, generados desde las fuentes
scripts/check.sh          verificaciones de CI
```

Cada versión es un archivo propio e inmutable: un cambio, por chico que sea, se publica como una versión nueva (menor si solo agrega, mayor si rompe compatibilidad). La CI rechaza cualquier edición de un archivo que ya salió en una release.

## Uso como dependencia

El paquete Composer `protocolo-mascotas-argentina/meidam-ar` instala las fuentes y `dist/`:

```json
{
    "repositories": [{ "type": "vcs", "url": "https://github.com/protocolo-mascotas-argentina/MEIDAM-AR" }],
    "require": { "protocolo-mascotas-argentina/meidam-ar": "^0.1" }
}
```

Los tags del repositorio (`v0.1.0`, `v0.2.0`…) versionan el paquete, no los documentos: una release puede traer una versión nueva de datos, del protocolo, o de ambos. Cada release adjunta un zip con todo el contenido.

## Contribuir

Ver [CONTRIBUTING.md](CONTRIBUTING.md).

## Licencia

[CC BY 4.0](LICENSE). Publicado por [Misión Mascota](https://misionmascota.org).
