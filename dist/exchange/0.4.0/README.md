# MEIDAM-AR Intercambio 0.4.0

Protocolo de intercambio de casos entre plataformas de MEIDAM-AR.

- Versión: 0.4.0
- Estado: Borrador
- Fecha de publicación: 2026-12-20
- Editor: Misión Mascota
- Licencia: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.es)
- Datos: [MEIDAM-AR 0.3.0](https://misionmascota.org/desarrolladores/estandar/0.3.0)
- Ruta base: `/meidam/v1`
- OpenAPI 3.1: <https://misionmascota.org/desarrolladores/intercambio/0.4.0/openapi.json>

## Propósito

MEIDAM-AR Intercambio define cómo dos plataformas de búsqueda de mascotas comparten casos de pérdida, hallazgo y avistamiento descritos con MEIDAM-AR. Toda plataforma que lo implementa expone los mismos puntos de acceso, de modo que el intercambio funciona en ambos sentidos.

El flujo central es la búsqueda: una plataforma envía uno de sus casos, la otra lo compara con los suyos y devuelve solo los candidatos que vale la pena revisar. Con esos candidatos, quien preguntó descarga fotos, compara imágenes y decide si sigue el caso.

Los datos de contacto nunca viajan por este protocolo. Quien reconoce a una mascota sigue origin.url y se comunica en la plataforma de origen.

Esta versión es un borrador: puede cambiar antes de la versión 1.0.0.

Desde 0.3.0, una plataforma puede además publicar sus casos de mascotas encontradas en otra que lo acepte (permiso opcional cases:write). La copia muestra su fuente y deriva todo contacto a origin.url.

## Convenciones

- **Transporte**: Solo HTTPS. Cuerpos JSON en UTF-8 (application/json).
- **Autenticación**: Cada plataforma emite claves a las demás. La clave viaja en la cabecera Authorization: Bearer <clave> y habilita permisos concretos.
- **Documentos**: Cada caso viaja como un documento MEIDAM-AR (mascota + un caso), sin la clave $schema. Cada documento declara su meidam_version.
- **Identidad**: Un caso se identifica por el par origin.publisher + origin.id. En las rutas, {id} es origin.id codificado según RFC 3986.
- **Paginación**: Por cursor opaco. La respuesta trae next_cursor; null indica el final. Un cursor puede vencer: ante 400 invalid-cursor se vuelve a empezar sin cursor.
- **Fechas y horas**: Fechas AAAA-MM-DD. Momentos (at) en ISO 8601 con zona horaria, por ejemplo 2026-11-20T14:05:00-03:00.
- **Ventana**: Se comparten casos actualizados en los últimos 180 días. Un caso cerrado (status distinto de A) se sigue compartiendo dentro de la ventana para que las copias se cierren.
- **Errores**: RFC 9457 (application/problem+json). El campo type es un URN urn:meidam-ar:problem:<código>.
- **Límites**: Cada plataforma fija los suyos y los informa en su descubrimiento. Al excederlos responde 429 con la cabecera Retry-After.
- **Versionado**: La versión mayor del protocolo va en la ruta (/meidam/v1). Dentro de una versión mayor, los clientes ignoran los campos que no conocen.

## Permisos

- `cases:read`: Leer casos, cambios y fotos
- `search`: Buscar casos parecidos
- `matches:write`: Proponer coincidencias
- `cases:write`: Publicar casos encontrados en la otra plataforma (opcional)

## Descubrimiento: `GET /.well-known/meidam.json`

Cada plataforma publica, sin autenticación, quién es y dónde atiende. El dominio que sirve el archivo es la identidad de la plataforma: publisher debe coincidir con él.

| Campo | Tipo | Descripción |
| --- | --- | --- |
| `publisher` **requerido** | string | Dominio de la plataforma |
| `name` **requerido** | string | Nombre para mostrar |
| `base_url` **requerido** | string | URL base del protocolo. Termina en la versión mayor, por ejemplo https://misionmascota.org/meidam/v1. |
| `protocol_versions` **requerido** | array | Versiones del protocolo que atiende |
| `meidam_versions` **requerido** | array | Versiones de MEIDAM-AR que produce y acepta |
| `keys_url` **requerido** | string | Dónde pedir una clave |
| `terms_url` **requerido** | string | Condiciones de uso de los datos |
| `contact_email` **requerido** | string | Correo del equipo técnico |
| `limits` | object | Límites por clave. per_minute, per_day y searches_per_day; con cases:write, también pushes_per_minute y pushes_per_day. |
| `capabilities` | array | Permisos opcionales que atiende. Por ejemplo ["cases:write"]. Sin el campo, solo atiende los obligatorios. |
| `directory_url` | string | Directorio de plataformas (opcional). Desde 0.4.0. URL HTTPS en el mismo origen que este archivo, por ejemplo https://misionmascota.org/.well-known/meidam-directory.json. Sin el campo, la plataforma no publica directorio. |

```json
{
    "publisher": "misionmascota.org",
    "name": "Misión Mascota",
    "base_url": "https://misionmascota.org/meidam/v1",
    "protocol_versions": [
        "0.3.0",
        "0.4.0"
    ],
    "meidam_versions": [
        "0.3.0"
    ],
    "keys_url": "https://misionmascota.org/desarrolladores",
    "terms_url": "https://misionmascota.org/desarrolladores/intercambio",
    "contact_email": "info@misionmascota.org",
    "limits": {
        "per_minute": 60,
        "per_day": 10000,
        "searches_per_day": 500,
        "pushes_per_minute": 30,
        "pushes_per_day": 200
    },
    "capabilities": [
        "cases:write"
    ],
    "directory_url": "https://misionmascota.org/.well-known/meidam-directory.json"
}
```

## Directorio de plataformas: `GET /.well-known/meidam-directory.json`

Optativo. Una plataforma puede publicar, sin autenticación, la lista corta de otras plataformas que conoce y que aceptaron figurar en ella. Sirve para encontrar plataformas, no para confiar en ellas: figurar no garantiza disponibilidad, compatibilidad ni autorización. Se anuncia con directory_url en el descubrimiento.

| Campo | Tipo | Descripción |
| --- | --- | --- |
| `directory_version` **requerido** | string | Versión del formato del directorio. "1" en esta versión del protocolo. |
| `publisher` **requerido** | string | Dominio de quien publica el directorio. Coincide con el publisher de su descubrimiento. |
| `updated_at` **requerido** | string | Último cambio de la lista. ISO 8601 con zona horaria. |
| `publishers` **requerido** | array | Dominios de las plataformas listadas. Nombres de host públicos en minúsculas, sin esquema, puerto ni ruta. Nunca claves, correos, permisos ni datos de casos. |

```json
{
    "directory_version": "1",
    "publisher": "misionmascota.org",
    "updated_at": "2026-12-20T10:00:00-03:00",
    "publishers": [
        "plataforma-a.example",
        "plataforma-b.example"
    ]
}
```

- Descubrir, verificar y autorizar son pasos distintos. Una plataforma encontrada en un directorio no recibe por eso claves, permisos ni casos.
- Para verificar un dominio listado se pide solo su /.well-known/meidam.json, por HTTPS, sin credenciales, sin seguir redirecciones a otro origen y con límites de tamaño, tiempo y cantidad.
- La identidad la declara el descubrimiento remoto, no el directorio: su publisher coincide con el dominio que lo sirve. Si no coincide, la entrada se descarta.
- Hay compatibilidad cuando ambas plataformas comparten al menos una versión del protocolo y una de MEIDAM-AR.
- Los directorios no se recorren en forma recursiva: el directorio de una plataforma descubierta no se consulta por el solo hecho de haberla descubierto.
- Que un dominio salga de un directorio no retira sus casos ni autoriza a redistribuirlos.

## `GET /meidam/v1/cases` · Listar casos

Permiso: `cases:read`.

Casos compartidos dentro de la ventana, del más reciente al más antiguo. Pensado para una primera carga o para consultar casos puntuales por identificador.

### Parámetros

| Nombre | Dónde | Tipo | Descripción |
| --- | --- | --- | --- |
| `type` | query | string | Tipo de caso. Valores: `lost`, `found`, `seen` |
| `species` | query | string | Especie. Valores: `D`, `C` |
| `state` | query | string | Provincia. Un valor de location.state. |
| `lat` | query | number | Latitud del centro. Junto con lng y radius_km. |
| `lng` | query | number | Longitud del centro |
| `radius_km` | query | number | Radio. Hasta 50 km. |
| `ids` | query | string | Identificadores. origin.id separados por comas, hasta 50. Excluye los demás filtros. Para seguir casos puntuales. |
| `limit` | query | integer | Tamaño de página. Hasta 100. Por omisión, 50. |
| `cursor` | query | string | Cursor |

### Respuesta 200

```json
{
    "data": [
        {
            "meidam_version": "0.3.0",
            "pet": {
                "species": "D",
                "name": "Toby",
                "name_response": true,
                "gender": "M",
                "breed": "Mestizo",
                "is_pure_bred": false,
                "date_of_birth": "2021-03-01",
                "is_exact_dob": false,
                "is_neutered": "Y",
                "size": 3,
                "weight_kg": 14.5,
                "coat_length": 1,
                "coat_pattern": "B",
                "coat_color_1": "#654321",
                "coat_color_2": "#FFFFFF",
                "eyes_color": "#5A3C28",
                "tail_type": "L",
                "ear_type": "C",
                "collar": "Y",
                "collar_color": "#FF0000",
                "idtag": "N",
                "description": "Mancha blanca en el pecho, muy sociable.",
                "photos": [
                    {
                        "url": "https://misionmascota.org/storage/1842/toby.jpg",
                        "thumbnail_url": "https://misionmascota.org/storage/1842/conversions/toby-thumbnail.jpg"
                    }
                ]
            },
            "lost_pet": {
                "status": "A",
                "source": "INTERNAL",
                "origin": {
                    "publisher": "misionmascota.org",
                    "id": "MMN 1842",
                    "url": "https://misionmascota.org/mascota/ficha/1842"
                },
                "lost_at": "2026-11-15",
                "reported_at": "2026-11-16",
                "location": {
                    "country": "AR",
                    "state": "Buenos Aires",
                    "city": "Lanús",
                    "zone": "Remedios de Escalada",
                    "postal_code": "1826",
                    "street": "Av. Hipólito Yrigoyen y 29 de Septiembre",
                    "lat": -34.727,
                    "lng": -58.395
                },
                "storytelling": "Se asustó con la pirotecnia y salió por el portón.",
                "reward_optin": true
            }
        }
    ],
    "next_cursor": "eyJpZCI6MTg0Mn0"
}
```

Errores: `invalid-request`, `invalid-cursor`, `unauthenticated`, `forbidden`, `rate-limited`.

## `GET /meidam/v1/cases/{id}` · Leer un caso

Permiso: `cases:read`.

Un caso compartido. Si dejó de compartirse, responde 410: la copia debe borrarse.

### Parámetros

| Nombre | Dónde | Tipo | Descripción |
| --- | --- | --- | --- |
| `id` **requerido** | path | string | origin.id del caso |

### Respuesta 200

```json
{
    "meidam_version": "0.3.0",
    "pet": {
        "species": "D",
        "name": "Toby",
        "name_response": true,
        "gender": "M",
        "breed": "Mestizo",
        "is_pure_bred": false,
        "date_of_birth": "2021-03-01",
        "is_exact_dob": false,
        "is_neutered": "Y",
        "size": 3,
        "weight_kg": 14.5,
        "coat_length": 1,
        "coat_pattern": "B",
        "coat_color_1": "#654321",
        "coat_color_2": "#FFFFFF",
        "eyes_color": "#5A3C28",
        "tail_type": "L",
        "ear_type": "C",
        "collar": "Y",
        "collar_color": "#FF0000",
        "idtag": "N",
        "description": "Mancha blanca en el pecho, muy sociable.",
        "photos": [
            {
                "url": "https://misionmascota.org/storage/1842/toby.jpg",
                "thumbnail_url": "https://misionmascota.org/storage/1842/conversions/toby-thumbnail.jpg"
            }
        ]
    },
    "lost_pet": {
        "status": "A",
        "source": "INTERNAL",
        "origin": {
            "publisher": "misionmascota.org",
            "id": "MMN 1842",
            "url": "https://misionmascota.org/mascota/ficha/1842"
        },
        "lost_at": "2026-11-15",
        "reported_at": "2026-11-16",
        "location": {
            "country": "AR",
            "state": "Buenos Aires",
            "city": "Lanús",
            "zone": "Remedios de Escalada",
            "postal_code": "1826",
            "street": "Av. Hipólito Yrigoyen y 29 de Septiembre",
            "lat": -34.727,
            "lng": -58.395
        },
        "storytelling": "Se asustó con la pirotecnia y salió por el portón.",
        "reward_optin": true
    }
}
```

Errores: `unauthenticated`, `forbidden`, `not-found`, `gone`, `rate-limited`.

## `GET /meidam/v1/changes` · Seguir los cambios

Permiso: `cases:read`.

Altas, modificaciones y bajas en orden, desde el comienzo de la ventana o desde el cursor indicado. Un cambio upsert trae el documento completo; un cambio delete solo trae el origen: la copia debe borrarse dentro de las 24 horas.

### Parámetros

| Nombre | Dónde | Tipo | Descripción |
| --- | --- | --- | --- |
| `limit` | query | integer | Tamaño de página. Hasta 500. Por omisión, 100. |
| `cursor` | query | string | Cursor. Sin cursor, desde el comienzo de la ventana. Una página vacía con next_cursor indica que no hay novedades: se vuelve a consultar más tarde con el mismo cursor. |

### Respuesta 200

```json
{
    "changes": [
        {
            "event": "upsert",
            "at": "2026-11-20T09:12:00-03:00",
            "origin": {
                "publisher": "misionmascota.org",
                "id": "MMN 1842",
                "url": "https://misionmascota.org/mascota/ficha/1842"
            },
            "document": {
                "meidam_version": "0.3.0",
                "pet": {
                    "species": "D",
                    "name": "Toby",
                    "name_response": true,
                    "gender": "M",
                    "breed": "Mestizo",
                    "is_pure_bred": false,
                    "date_of_birth": "2021-03-01",
                    "is_exact_dob": false,
                    "is_neutered": "Y",
                    "size": 3,
                    "weight_kg": 14.5,
                    "coat_length": 1,
                    "coat_pattern": "B",
                    "coat_color_1": "#654321",
                    "coat_color_2": "#FFFFFF",
                    "eyes_color": "#5A3C28",
                    "tail_type": "L",
                    "ear_type": "C",
                    "collar": "Y",
                    "collar_color": "#FF0000",
                    "idtag": "N",
                    "description": "Mancha blanca en el pecho, muy sociable.",
                    "photos": [
                        {
                            "url": "https://misionmascota.org/storage/1842/toby.jpg",
                            "thumbnail_url": "https://misionmascota.org/storage/1842/conversions/toby-thumbnail.jpg"
                        }
                    ]
                },
                "lost_pet": {
                    "status": "A",
                    "source": "INTERNAL",
                    "origin": {
                        "publisher": "misionmascota.org",
                        "id": "MMN 1842",
                        "url": "https://misionmascota.org/mascota/ficha/1842"
                    },
                    "lost_at": "2026-11-15",
                    "reported_at": "2026-11-16",
                    "location": {
                        "country": "AR",
                        "state": "Buenos Aires",
                        "city": "Lanús",
                        "zone": "Remedios de Escalada",
                        "postal_code": "1826",
                        "street": "Av. Hipólito Yrigoyen y 29 de Septiembre",
                        "lat": -34.727,
                        "lng": -58.395
                    },
                    "storytelling": "Se asustó con la pirotecnia y salió por el portón.",
                    "reward_optin": true
                }
            }
        },
        {
            "event": "delete",
            "at": "2026-11-20T10:40:00-03:00",
            "origin": {
                "publisher": "misionmascota.org",
                "id": "MMN 1790",
                "url": "https://misionmascota.org/mascota/ficha/1790"
            }
        }
    ],
    "next_cursor": "eyJzZXEiOjQ0MTJ9"
}
```

Errores: `invalid-cursor`, `unauthenticated`, `forbidden`, `rate-limited`.

## `GET /meidam/v1/cases/{id}/media` · Fotos de un caso

Permiso: `cases:read`.

Las fotos públicas del animal, en tamaño completo, para comparar imágenes. Se piden solo para los candidatos que vale la pena revisar.

### Parámetros

| Nombre | Dónde | Tipo | Descripción |
| --- | --- | --- | --- |
| `id` **requerido** | path | string | origin.id del caso |

### Respuesta 200

```json
{
    "photos": [
        {
            "url": "https://misionmascota.org/storage/1842/toby.jpg",
            "thumbnail_url": "https://misionmascota.org/storage/1842/conversions/toby-thumbnail.jpg"
        }
    ]
}
```

Errores: `unauthenticated`, `forbidden`, `not-found`, `gone`, `rate-limited`.

## `POST /meidam/v1/search` · Buscar casos parecidos

Permiso: `search`.

Se envía un caso propio; quien responde lo compara con sus casos de tipo opuesto (una pérdida contra hallazgos y avistamientos, y viceversa) y devuelve hasta 20 candidatos que superan su propio umbral, del más parecido al menos parecido. Los documentos de la respuesta no traen fotos. Quien responde puede, además, revisar el caso recibido por su cuenta y seguirlo si lo considera prometedor. La respuesta indica en engine con qué motor se calcularon los puntajes; el de Misión Mascota se describe en el anexo Comparación de casos.

### Solicitud

Un documento con pet y un caso, que incluye origin. Requiere al menos pet.species, pet.size y pet.coat_color_1.

```json
{
    "meidam_version": "0.3.0",
    "pet": {
        "species": "D",
        "gender": "M",
        "size": 3,
        "coat_length": 1,
        "coat_pattern": "B",
        "coat_color_1": "#654321",
        "coat_color_2": "#FFFFFF",
        "collar": "Y",
        "collar_color": "#FF0000",
        "idtag": "N",
        "description": "Macho mediano, marrón con el pecho blanco. Collar rojo sin chapita."
    },
    "found_pet": {
        "status": "A",
        "found_at": "2026-11-17",
        "reported_at": "2026-11-17",
        "source": "INTERNAL",
        "origin": {
            "publisher": "otraplataforma.org",
            "id": "F-5521",
            "url": "https://otraplataforma.org/casos/F-5521"
        },
        "location": {
            "country": "AR",
            "state": "Buenos Aires",
            "city": "Lanús",
            "zone": "Monte Chingolo",
            "street": "Camino General Belgrano y Río de Janeiro",
            "lat": -34.733,
            "lng": -58.352
        },
        "storytelling": "Estaba en la parada del colectivo, asustado pero sano."
    }
}
```

### Respuesta 200

```json
{
    "engine": "misionmascota-petcompare/14",
    "candidates": [
        {
            "score": 87,
            "breakdown": {
                "physical": 91,
                "distance_km": 4.2,
                "days_apart": 2
            },
            "document": {
                "meidam_version": "0.3.0",
                "pet": {
                    "species": "D",
                    "name": "Toby",
                    "name_response": true,
                    "gender": "M",
                    "breed": "Mestizo",
                    "is_pure_bred": false,
                    "date_of_birth": "2021-03-01",
                    "is_exact_dob": false,
                    "is_neutered": "Y",
                    "size": 3,
                    "weight_kg": 14.5,
                    "coat_length": 1,
                    "coat_pattern": "B",
                    "coat_color_1": "#654321",
                    "coat_color_2": "#FFFFFF",
                    "eyes_color": "#5A3C28",
                    "tail_type": "L",
                    "ear_type": "C",
                    "collar": "Y",
                    "collar_color": "#FF0000",
                    "idtag": "N",
                    "description": "Mancha blanca en el pecho, muy sociable."
                },
                "lost_pet": {
                    "status": "A",
                    "source": "INTERNAL",
                    "origin": {
                        "publisher": "misionmascota.org",
                        "id": "MMN 1842",
                        "url": "https://misionmascota.org/mascota/ficha/1842"
                    },
                    "lost_at": "2026-11-15",
                    "reported_at": "2026-11-16",
                    "location": {
                        "country": "AR",
                        "state": "Buenos Aires",
                        "city": "Lanús",
                        "zone": "Remedios de Escalada",
                        "postal_code": "1826",
                        "street": "Av. Hipólito Yrigoyen y 29 de Septiembre",
                        "lat": -34.727,
                        "lng": -58.395
                    },
                    "storytelling": "Se asustó con la pirotecnia y salió por el portón.",
                    "reward_optin": true
                }
            }
        }
    ]
}
```

Errores: `invalid-document`, `insufficient-pet`, `unauthenticated`, `forbidden`, `rate-limited`.

## `POST /meidam/v1/matches` · Proponer una coincidencia

Permiso: `matches:write`.

Avisa que un caso de quien responde parece el mismo animal que un caso de quien envía. Se envía solo después de que una persona del equipo de quien envía la revisó. Quien recibe la procesa con su propio circuito de moderación.

### Solicitud

```json
{
    "case": {
        "publisher": "misionmascota.org",
        "id": "MMN 1842",
        "url": "https://misionmascota.org/mascota/ficha/1842"
    },
    "candidate": {
        "publisher": "otraplataforma.org",
        "id": "F-5521",
        "url": "https://otraplataforma.org/casos/F-5521"
    },
    "score": 87,
    "note": "Misma mancha blanca en el pecho y collar rojo."
}
```

### Respuesta 202

```json
{
    "id": "MMS 412",
    "status": "received"
}
```

Errores: `invalid-request`, `unauthenticated`, `forbidden`, `not-found`, `rate-limited`.

## `POST /meidam/v1/cases` · Publicar un caso encontrado

Permiso: `cases:write`. Opcional: quien lo atiende lo anuncia en `capabilities`.

Envía uno de tus casos de mascota encontrada para que quien responde lo publique en su plataforma, con la fuente a la vista y un enlace a origin.url para todo contacto. Es opcional: quien lo atiende lo anuncia en capabilities. En esta versión solo se acepta found_pet. Reglas: origin.publisher es tu dominio y origin.url apunta a él por https; origin.id no lleva barras (/), porque va en la ruta de /cases/inbound/{id}; pet.photos lleva entre 1 y 6 fotos públicas del animal (quien responde las descarga después de contestar); found_at no es futura ni tiene más de 60 días; location trae lat y lng, o state y city. Volver a enviar el mismo origin.id actualiza la copia y renueva su vigencia; cambiar found_pet.status la cierra. Quien responde puede retener el caso para revisarlo antes de publicarlo. Con dry_run=1 solo valida y responde 200 {"valid": true}, sin guardar nada.

### Parámetros

| Nombre | Dónde | Tipo | Descripción |
| --- | --- | --- | --- |
| `dry_run` | query | integer | Solo validar. Valores: `0`, `1`. Con 1 no se guarda nada. |

### Solicitud

```json
{
    "meidam_version": "0.3.0",
    "pet": {
        "species": "D",
        "gender": "M",
        "size": 3,
        "coat_length": 1,
        "coat_color_1": "#654321",
        "coat_color_2": "#FFFFFF",
        "collar": "Y",
        "description": "Mancha blanca en el pecho, muy sociable.",
        "photos": [
            {
                "url": "https://otraplataforma.org/fotos/F-5521-1.jpg"
            }
        ]
    },
    "found_pet": {
        "status": "A",
        "found_at": "2026-11-28",
        "origin": {
            "publisher": "otraplataforma.org",
            "id": "F-5521",
            "url": "https://otraplataforma.org/casos/F-5521"
        },
        "location": {
            "country": "AR",
            "state": "Buenos Aires",
            "city": "Lanús",
            "lat": -34.706,
            "lng": -58.392
        },
        "storytelling": "Estaba en la parada del colectivo, asustado pero sano."
    }
}
```

### Respuesta 202

```json
{
    "id": "MMP 31",
    "origin": {
        "publisher": "otraplataforma.org",
        "id": "F-5521",
        "url": "https://otraplataforma.org/casos/F-5521"
    },
    "status": "received"
}
```

Errores: `invalid-request`, `invalid-document`, `unauthenticated`, `forbidden`, `rejected-case`, `rate-limited`.

## `GET /meidam/v1/cases/inbound/{id}` · Estado de un caso publicado

Permiso: `cases:write`. Opcional: quien lo atiende lo anuncia en `capabilities`.

En qué quedó un caso que enviaste: received (en proceso), held (retenido para revisión), published (publicado, con url), rejected (rechazado en moderación, con reason), failed (no se pudo procesar, por ejemplo ninguna foto descargable, con reason) o withdrawn (retirado). No hay avisos automáticos: se consulta.

### Parámetros

| Nombre | Dónde | Tipo | Descripción |
| --- | --- | --- | --- |
| `id` **requerido** | path | string | origin.id de tu caso |

### Respuesta 200

```json
{
    "id": "MMP 31",
    "origin": {
        "publisher": "otraplataforma.org",
        "id": "F-5521",
        "url": "https://otraplataforma.org/casos/F-5521"
    },
    "status": "published",
    "url": "https://misionmascota.org/mascota/ficha/2210",
    "updated_at": "2026-11-28T14:05:00-03:00"
}
```

Errores: `unauthenticated`, `forbidden`, `not-found`, `rate-limited`.

## `DELETE /meidam/v1/cases/inbound/{id}` · Retirar un caso publicado

Permiso: `cases:write`. Opcional: quien lo atiende lo anuncia en `capabilities`.

Quien responde deja de mostrar la copia al instante. Es la vía para cumplir cuando quien publicó en origen pide retirarla. Volver a enviar el caso con POST /cases lo vuelve a poner en proceso.

### Parámetros

| Nombre | Dónde | Tipo | Descripción |
| --- | --- | --- | --- |
| `id` **requerido** | path | string | origin.id de tu caso |

### Respuesta 200

```json
{
    "id": "MMP 31",
    "origin": {
        "publisher": "otraplataforma.org",
        "id": "F-5521",
        "url": "https://otraplataforma.org/casos/F-5521"
    },
    "status": "withdrawn",
    "updated_at": "2026-11-29T09:12:00-03:00"
}
```

Errores: `unauthenticated`, `forbidden`, `not-found`, `rate-limited`.

## Errores

| Código | Estado | Título | Detalle |
| --- | --- | --- | --- |
| `urn:meidam-ar:problem:invalid-request` | 400 | Solicitud inválida | Un parámetro falta, sobra o tiene un valor no válido. |
| `urn:meidam-ar:problem:invalid-cursor` | 400 | Cursor inválido o vencido | Volver a empezar sin cursor. |
| `urn:meidam-ar:problem:unauthenticated` | 401 | Sin autenticar | Falta la clave o no es válida. |
| `urn:meidam-ar:problem:forbidden` | 403 | Sin permiso | La clave no tiene el permiso necesario, o está pausada o revocada. |
| `urn:meidam-ar:problem:not-found` | 404 | No encontrado | El caso no existe o nunca se compartió. |
| `urn:meidam-ar:problem:rejected-case` | 409 | Caso rechazado | Quien recibe rechazó el caso en moderación y no lo vuelve a evaluar. Escribí a su equipo técnico si creés que es un error. |
| `urn:meidam-ar:problem:gone` | 410 | Ya no se comparte | El caso se compartió y dejó de compartirse. La copia debe borrarse. |
| `urn:meidam-ar:problem:invalid-document` | 422 | Documento inválido | El documento no cumple MEIDAM-AR o le falta origin. El detalle va en errors. |
| `urn:meidam-ar:problem:insufficient-pet` | 422 | Mascota insuficiente para buscar | Una búsqueda requiere al menos pet.species, pet.size y pet.coat_color_1. |
| `urn:meidam-ar:problem:rate-limited` | 429 | Límite excedido | Reintentar después de los segundos indicados en Retry-After. |

```json
{
    "type": "urn:meidam-ar:problem:insufficient-pet",
    "title": "Mascota insuficiente para buscar",
    "status": 422,
    "detail": "Falta pet.size."
}
```

## Obligaciones

- Implementar todos los puntos de acceso obligatorios de esta versión y publicar el archivo de descubrimiento. Los opcionales que se atiendan se anuncian en capabilities.
- No enviar nunca datos de contacto: ni en campos, ni en textos libres, ni en fotos.
- Compartir solo fotos del animal que sean públicas en la plataforma de origen. Nunca afiches ni fotos con personas.
- Redondear las coordenadas a tres decimales antes de compartirlas.
- No compartir casos cuyos responsables se opusieron, ni casos importados de otras fuentes sin derecho a redistribuirlos.
- Borrar una copia dentro de las 24 horas de recibir un cambio delete o una respuesta 410, y descartar las copias no actualizadas en 180 días.
- Usar los datos solo para reunir mascotas con sus familias. No revenderlos ni cederlos.
- Mostrar el origen de cada caso ajeno, con un enlace a origin.url.
- Rechazar búsquedas sin origin y devolver como máximo 20 candidatos por búsqueda.
- Proponer coincidencias solo después de una revisión humana.
- Publicar casos en otra plataforma (cases:write) solo con el consentimiento de quien los publicó en origen, y retirarlos con DELETE /cases/inbound/{id} dentro de las 24 horas en que lo pida o en que el caso deje de compartirse.
- Quien recibe casos por cases:write muestra su fuente con un enlace a origin.url, no ofrece un contacto propio para ellos y no los vuelve a compartir con terceros.
- Listar en el directorio solo plataformas que aceptaron figurar en él, y sacarlas cuando lo pidan.

## Anexo: Comparación de casos

Motor: `misionmascota-petcompare/14`.

Este anexo es informativo. Describe cómo Misión Mascota decide qué pares de casos comparar y cómo calcula su parecido, con la precisión necesaria para reproducir sus resultados. Ninguna plataforma está obligada a usarlo: cada una responde las búsquedas con su propio motor y lo nombra en engine.

Describe exactamente el motor misionmascota-petcompare/14, incluidos los comportamientos que una versión futura podría corregir. Cuando el motor cambie, se publicará una versión nueva de este protocolo con el anexo actualizado. La intención declarada es que la preselección y el puntaje lleguen a ser el mecanismo común entre plataformas (ver Previsto).

Notación: a y b son los valores de un mismo campo en los dos casos; ∅ significa que un criterio no aplica y queda fuera de la suma; trunc(x) descarta la parte decimal; lineal(d, t) = 1 − d/t si d ≤ t y 0 si no. Un dato ausente es un campo null o faltante en el documento.

### A. Puntaje

El puntaje compara dos mascotas, la de una pérdida y la de un hallazgo o avistamiento. Todas las reglas son simétricas: intercambiar los lados no cambia el resultado.

#### Condiciones excluyentes

- Especie distinta: el puntaje es 0 y el peso aplicable es la suma de todos los pesos (535), de modo que el porcentaje es 0.
- Sexo igual en los dos lados, incluso ausente en ambos: m = 1.
- Sexo distinto con uno de los lados en U: m = 0,85.
- Sexo distinto sin U de por medio (M contra F, o un sexo ausente contra M o F): se descarta igual que por especie.

#### Criterios

Cada criterio k da un valor s_k entre 0 y 1, o ∅. Salvo que la tabla diga otra cosa, si el dato falta en los dos lados el criterio es ∅, y si falta en uno solo vale lo que indica la columna «Falta de un lado».

| Criterio | Peso | Campos | Regla | Falta de un lado | En Intercambio |
| --- | --- | --- | --- | --- | --- |
| `breed_id` | 120 | `breed_id` | Igualdad exacta del identificador de raza en el catálogo de la plataforma: 1 o 0. | 0 | No |
| `size` | 100 | `size` | lineal(\|a − b\|, 2) | 0 | Sí |
| `coat_colors` | 90 | `coat_color_1`, `coat_color_2`, `coat_color_3` | Ver Colores del pelaje. | 0 (ningún color de un lado) | Sí |
| `distance_bonus` | 50 | `location.lat`, `location.lng` | 1 si δ ≤ 0; 0 si δ ≥ R; si no, 1 − δ/R | no aplica (sin δ o sin R) | Sí |
| `tags` | 40 | `etiquetas` | Ver Etiquetas. Peso ganado. | no aplica (ninguna compartida) | No |
| `collar_color` | 30 | `collar_color` | sim(a, b) | 0 | Sí |
| `tail_length` | 25 | `tail_length` | lineal(\|a − b\|, 2) | 0 | Sí |
| `collar` | 20 | `collar` | iguales 1; uno es U 0,5; distintos 0 | 0, o 0,5 si el otro es U | Sí |
| `idtag` | 20 | `idtag` | Y y Y 1; N y N o U y U 0,5; uno es U 0,5; Y y N 0 | 0,5 | Sí |
| `coat_length` | 15 | `coat_length` | 1 − \|a − b\| / max(a, b); 0 si los dos son 0 | 0 | Sí |
| `neutered` | 10 | `is_neutered` | ausente cuenta como U; iguales 1; uno es U 0,5; Y y N 0 | 1 si el otro es U; si no, 0,5 | Sí |
| `eyes_color` | 10 | `eyes_color` | sim(a, b) | 0 | Sí |
| `age` | 5 | `date_of_birth` | lineal(\|a − b\|, 6), con a y b en años cumplidos al momento de comparar | 0 | Sí |

sim(a, b) es el parecido entre dos colores: sim = lineal(ΔE, 25), donde ΔE es la distancia CIE76 entre ambos en el espacio CIELAB. Para obtenerla, cada color #RRGGBB se divide por 255, se linealiza (c ≤ 0,04045 ? c/12,92 : ((c + 0,055)/1,055)^2,4), se lleva a XYZ con la matriz sRGB D65 y se normaliza por el blanco (0,95047; 1; 1,08883). Luego f(t) = t^(1/3) si t > 0,008856 y 7,787·t + 16/116 si no, y L* = 116·f(Y) − 16, a* = 500·(f(X) − f(Y)), b* = 200·(f(Y) − f(Z)). Un color que no se puede leer da sim = 0.

```text
X = (0,4124564·r + 0,3575761·g + 0,1804375·b) / 0,95047
Y =  0,2126729·r + 0,7151522·g + 0,0721750·b
Z = (0,0193339·r + 0,1191920·g + 0,9503041·b) / 1,08883
ΔE = √((L₁ − L₂)² + (a₁ − a₂)² + (b₁ − b₂)²)
```

#### Colores del pelaje

Cada lado tiene hasta tres colores en posiciones fijas (coat_color_1 a coat_color_3), con huecos posibles. Si ningún lado tiene colores el criterio es ∅; si solo uno no tiene, vale 0. Si no, se mezclan dos medidas:

- Por posición, P: para cada posición i ocupada en los dos lados se suma w_i · sim(aᵢ, bᵢ), con w = (0,50; 0,30; 0,20), y se divide por la suma de esos w_i. Sin ninguna posición en común, P = 0.
- Emparejamiento libre, G: se quitan los huecos y se forman todos los pares (color de un lado, color del otro). Se ordenan por sim de mayor a menor (en caso de empate se conserva el orden en que se formaron, primero por color del primer lado y después del segundo) y se toman en ese orden los pares cuyos dos colores todavía no se usaron. G es la suma de sus sim dividida por la cantidad de colores del lado que tiene más, con tope 1.

```text
s_coat_colors = min(1; 0,45·P + 0,55·G)
```

#### Etiquetas

Las etiquetas son rasgos cargados como texto corto (una mancha, una cicatriz, una conducta), cada una en una faceta. Solo cuentan las que los dos casos comparten: una etiqueta presente de un lado y no del otro se toma como algo que nadie anotó, no como una diferencia. Sin etiquetas compartidas el criterio es ∅.

Cada etiqueta vale según su rareza en todo el catálogo de la plataforma: idf(t) = ln(1 + N/(1 + n_t)) / ln(1 + N), donde N es la cantidad de mascotas y n_t las que llevan esa etiqueta. Una etiqueta que nadie usó todavía vale 1. Para cada faceta f con etiquetas compartidas, E_f es la suma de sus idf:

```text
s_tags = 1 − Π_f (1 − techo_f · (1 − e^(−1,6·E_f)))
```

Las etiquetas tienen peso ganado: suman al peso aplicable solo lo que aportaron (40 · s_tags), así que pueden subir un par pero nunca bajarlo.

#### Suma y porcentaje

```text
S   = m · Σ W_k · s_k                              (k con s_k ≠ ∅)
W_a = Σ W_k  (k ≠ tags, s_k ≠ ∅)  +  40 · s_tags  (si s_tags ≠ ∅)
W_a = 1 si la suma anterior es 0
%   = trunc(100 · S / W_a)
```

El multiplicador m reduce S y no W_a: con un sexo en U, ni el par más parecido supera 85. physical es el mismo porcentaje calculado sin distancia, con distance_bonus = ∅.

| Constante | Valor | Uso |
| --- | --- | --- |
| Suma de pesos | 535 | Peso aplicable cuando la especie o el sexo descartan el par. |
| Multiplicador por sexo U | 0,85 | Si un lado es U y el otro no. |
| Umbral de color | 25 | Distancia ΔE*ab a partir de la cual dos colores no se parecen nada. |
| Pesos por posición | 0,50 · 0,30 · 0,20 | Color principal, secundario y terciario. |
| Énfasis por posición | 0,45 | Parte por posición en la mezcla de colores; el resto (0,55) es el emparejamiento libre. |
| Saturación de etiquetas | 1,6 | Con E_f = 1 la faceta llega a 0,80 de su techo; con E_f = 2, a 0,96. |
| Techo por faceta | marca 1,00 · accesorio 0,36 · salud 0,27 · conducta 0,18 | Una etiqueta sin faceta conocida cuenta como marca. |
| Radio terrestre | 6371 km | Para la distancia haversine. |
| Kilómetros por grado de latitud | 111 | Para el recuadro de preselección. |

#### Criterios que no se activan en Intercambio

breed_id y tags se describen completos pero nunca se activan con un caso recibido: MEIDAM-AR solo trae la raza como texto libre (el catálogo de razas está previsto) y no trae etiquetas. Contra un caso de otra plataforma son siempre ∅.

### B. Preselección

La preselección decide qué pares se puntúan. Es la que Misión Mascota usa entre sus propios casos y la referencia para un futuro mecanismo común. Empareja pérdidas con hallazgos y pérdidas con avistamientos, en los dos sentidos: cuando una pérdida se publica o cambia se buscan sus candidatos, y cuando se publica o cambia un hallazgo o avistamiento se buscan las pérdidas que lo alcanzan. Los dos casos deben estar activos y tener coordenadas.

#### Radio que crece con el tiempo

Cada pérdida tiene un radio de búsqueda que crece de forma continua con el tiempo transcurrido desde lost_at hasta el momento t de la búsqueda, medido en meses con fracción: k son los meses calendario completos, A = lost_at + k meses y B = lost_at + (k + 1) meses, y la fracción es la parte del mes en curso ya transcurrida, en días con fracción. Si t es anterior a lost_at, el radio es R₀.

```text
meses = k + (t − A) / (B − A)
R(t)  = min(R_max; max(R₀; trunc((2·meses + 1) · R₀)))
```

Con los valores por defecto: 60 km en el momento de la pérdida, 180 km al cumplir un mes, 300 km al cumplir dos, hasta 1500 km. A los cinco días ya son unos 80 km.

#### Desde la pérdida

- Misma especie.
- Sexo del candidato igual al de la pérdida o U. Una pérdida en U, o sin sexo, solo encuentra candidatos en U.
- Fecha del candidato (found_at o seen_at) igual o posterior a lost_at − margen.
- Ubicación del candidato dentro del recuadro de ±R/111 grados de latitud y ±R/(111 · cos lat) de longitud alrededor de la pérdida. En este sentido no se verifica la distancia exacta: un candidato en una esquina del recuadro, hasta R·√2, se puntúa igual, con distance_bonus = 0.

#### Desde el hallazgo o avistamiento

- Pérdidas de la misma especie, con lost_at igual o anterior a la fecha del hallazgo.
- Si el sexo del hallazgo no es U, la pérdida debe tener el mismo; una pérdida en U queda afuera. Un hallazgo sin sexo solo alcanza pérdidas sin sexo.
- Dentro del recuadro de R_max y, después, a una distancia δ ≤ R(t) de esa pérdida.

δ es la distancia haversine entre las coordenadas de los dos casos, con radio terrestre de 6371 km. El par se puntúa con δ y con el R(t) de la pérdida, y se guarda con el porcentaje y la distancia truncada a kilómetros. Desde 0,8 · U_c pasa a revisión (alertas y comparación de fotos, fuera de este anexo); desde U_c se muestra como coincidencia.

| Parámetro | Nombre | Por defecto | Uso |
| --- | --- | --- | --- |
| R₀ | Radio base | 60 km | Radio de búsqueda de una pérdida en el momento en que se pierde, y radio fijo de la búsqueda entre plataformas. |
| R_max | Radio máximo | 1500 km | Tope del radio que crece con el tiempo. |
| U_c | Umbral de coincidencia | 80 | Porcentaje desde el cual un par se muestra como coincidencia. Desde 0,8 · U_c el par pasa a revisión. |
| margen | Margen de fechas | 0 días | Días antes de la pérdida que se aceptan en un barrido periódico. Al publicar o editar un caso es 0. |

### C. Búsqueda entre plataformas

Así responde Misión Mascota a POST /search. Usa el mismo puntaje que la sección A y una preselección propia que, por ahora, se aparta de la sección B en lo siguiente:

- Candidatos: casos activos del tipo opuesto (para una pérdida, hallazgos y avistamientos; para un hallazgo o avistamiento, pérdidas), de la misma especie y compartidos con otras plataformas. El sexo no se preselecciona: lo resuelve el puntaje.
- Fechas: para una pérdida, candidatos con fecha igual o posterior a lost_at; para un hallazgo o avistamiento, pérdidas con lost_at igual o anterior a su fecha.
- Lugar: si el caso recibido trae lat y lng, candidatos dentro del recuadro de R₀ y con δ ≤ R₀, redondeada a 0,1 km antes de comparar. Si no las trae, candidatos de la misma provincia (location.state) y distance_bonus = ∅.
- Hasta 500 candidatos por tipo, los más cercanos en el tiempo al caso recibido.
- Criterios omitidos: si el caso recibido no informa un campo, el criterio que lo usa es ∅ en lugar de seguir su regla de dato ausente (date_of_birth → age, coat_color_1 → coat_colors, is_neutered → neutered, y size, eyes_color, coat_length, tail_length, collar, collar_color e idtag con su mismo nombre). Si el caso recibido lo informa y el propio no, rige la regla normal.
- R fijo: el puntaje usa R = R₀ para distance_bonus.

```text
score = min(100; %)
corte: score ≥ 0,8 · U_c
orden: score + 10 · max(0; 1 − días/90) + 5 · max(0; 1 − δ/R₀)
```

días es la diferencia absoluta en días entre las fechas de los dos casos; sin δ, la parte por cercanía es 0. Los bonos solo ordenan: el score que se devuelve no los incluye. Vuelven hasta 20 candidatos, con breakdown.physical, breakdown.distance_km y breakdown.days_apart.

### D. Vectores de referencia

Cada vector es un par de documentos MEIDAM-AR (una pérdida a la izquierda, un hallazgo a la derecha) y el momento at en que se comparan (ISO 8601 con zona horaria; importa para el radio y para la edad), con los parámetros por defecto. expected indica si la preselección de la sección B toma el par y qué devuelve el puntaje: el valor de cada criterio (null es ∅), S, W_a, el porcentaje, physical, δ y R. Se generaron con el motor descrito, y Misión Mascota verifica en cada cambio que los sigue reproduciendo.

#### Mismo animal (`identicos`)

Las dos descripciones coinciden en todo. La chapita N contra N vale 0,5: el motor no premia la ausencia compartida.

Momento: `2026-11-20T12:00:00-03:00`.

```json
{
    "left": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "lost_pet": {
            "status": "A",
            "lost_at": "2026-11-15",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.727,
                "lng": -58.395
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "P-1",
                "url": "https://ejemplo.org/casos/P-1"
            }
        }
    },
    "right": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "found_pet": {
            "status": "A",
            "found_at": "2026-11-17",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.733,
                "lng": -58.352
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "H-1",
                "url": "https://ejemplo.org/casos/H-1"
            }
        }
    }
}
```

```json
{
    "preselected": true,
    "excluded_by": null,
    "criteria": {
        "breed_id": null,
        "size": 1,
        "age": 1,
        "coat_colors": 1,
        "eyes_color": 1,
        "coat_length": 1,
        "tail_length": null,
        "neutered": 1,
        "collar": 1,
        "collar_color": 1,
        "idtag": 0.5,
        "tags": null,
        "distance_bonus": 0.9514
    },
    "score": 337.5696,
    "applicable_weight": 350,
    "percentage": 96,
    "physical": 96,
    "distance_km": 4,
    "radius_km": 82
}
```

#### Sexo sin determinar de un lado (`sexo-indeterminado`)

Igual al anterior, pero quien lo encontró no pudo establecer el sexo. El multiplicador 0,85 baja el puntaje y no el peso aplicable.

Momento: `2026-11-20T12:00:00-03:00`.

```json
{
    "left": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "lost_pet": {
            "status": "A",
            "lost_at": "2026-11-15",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.727,
                "lng": -58.395
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "P-1",
                "url": "https://ejemplo.org/casos/P-1"
            }
        }
    },
    "right": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "U",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "found_pet": {
            "status": "A",
            "found_at": "2026-11-17",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.733,
                "lng": -58.352
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "H-1",
                "url": "https://ejemplo.org/casos/H-1"
            }
        }
    }
}
```

```json
{
    "preselected": true,
    "excluded_by": null,
    "criteria": {
        "breed_id": null,
        "size": 1,
        "age": 1,
        "coat_colors": 1,
        "eyes_color": 1,
        "coat_length": 1,
        "tail_length": null,
        "neutered": 1,
        "collar": 1,
        "collar_color": 1,
        "idtag": 0.5,
        "tags": null,
        "distance_bonus": 0.9514
    },
    "score": 286.9342,
    "applicable_weight": 350,
    "percentage": 81,
    "physical": 82,
    "distance_km": 4,
    "radius_km": 82
}
```

#### Datos que faltan de un lado (`datos-faltantes`)

El hallazgo no informa ojos, color de collar, castración, nacimiento ni segundo color. Cada criterio sigue su propia regla para el dato ausente.

Momento: `2026-11-20T12:00:00-03:00`.

```json
{
    "left": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "lost_pet": {
            "status": "A",
            "lost_at": "2026-11-15",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.727,
                "lng": -58.395
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "P-1",
                "url": "https://ejemplo.org/casos/P-1"
            }
        }
    },
    "right": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "collar": "Y",
            "idtag": "N"
        },
        "found_pet": {
            "status": "A",
            "found_at": "2026-11-17",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.733,
                "lng": -58.352
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "H-1",
                "url": "https://ejemplo.org/casos/H-1"
            }
        }
    }
}
```

```json
{
    "preselected": true,
    "excluded_by": null,
    "criteria": {
        "breed_id": null,
        "size": 1,
        "age": 0,
        "coat_colors": 0.725,
        "eyes_color": 0,
        "coat_length": 1,
        "tail_length": null,
        "neutered": 0.5,
        "collar": 1,
        "collar_color": 0,
        "idtag": 0.5,
        "tags": null,
        "distance_bonus": 0.9514
    },
    "score": 262.8196,
    "applicable_weight": 350,
    "percentage": 75,
    "physical": 71,
    "distance_km": 4,
    "radius_km": 82
}
```

#### Colores en otro orden (`colores-en-otro-orden`)

Los mismos dos colores en posiciones invertidas, más un tercero. La parte por posición casi no suma; el emparejamiento libre sí.

Momento: `2026-11-20T12:00:00-03:00`.

```json
{
    "left": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "lost_pet": {
            "status": "A",
            "lost_at": "2026-11-15",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.727,
                "lng": -58.395
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "P-1",
                "url": "https://ejemplo.org/casos/P-1"
            }
        }
    },
    "right": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#FFFFFF",
            "coat_color_2": "#654321",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N",
            "coat_color_3": "#000000"
        },
        "found_pet": {
            "status": "A",
            "found_at": "2026-11-17",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.733,
                "lng": -58.352
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "H-1",
                "url": "https://ejemplo.org/casos/H-1"
            }
        }
    }
}
```

```json
{
    "preselected": true,
    "excluded_by": null,
    "criteria": {
        "breed_id": null,
        "size": 1,
        "age": 1,
        "coat_colors": 0.3667,
        "eyes_color": 1,
        "coat_length": 1,
        "tail_length": null,
        "neutered": 1,
        "collar": 1,
        "collar_color": 1,
        "idtag": 0.5,
        "tags": null,
        "distance_bonus": 0.9514
    },
    "score": 280.5696,
    "applicable_weight": 350,
    "percentage": 80,
    "physical": 77,
    "distance_km": 4,
    "radius_km": 82
}
```

#### Radio ampliado por el tiempo (`radio-ampliado`)

Dos meses y cinco días después de la pérdida el radio pasó de 60 a 321 km: un hallazgo a unos 120 km entra en la preselección, y el criterio de distancia aporta 0,63 de su peso en lugar de casi 1.

Momento: `2027-01-20T12:00:00-03:00`.

```json
{
    "left": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "lost_pet": {
            "status": "A",
            "lost_at": "2026-11-15",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.727,
                "lng": -58.395
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "P-1",
                "url": "https://ejemplo.org/casos/P-1"
            }
        }
    },
    "right": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "found_pet": {
            "status": "A",
            "found_at": "2027-01-10",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -33.646,
                "lng": -58.395
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "H-1",
                "url": "https://ejemplo.org/casos/H-1"
            }
        }
    }
}
```

```json
{
    "preselected": true,
    "excluded_by": null,
    "criteria": {
        "breed_id": null,
        "size": 1,
        "age": 1,
        "coat_colors": 1,
        "eyes_color": 1,
        "coat_length": 1,
        "tail_length": null,
        "neutered": 1,
        "collar": 1,
        "collar_color": 1,
        "idtag": 0.5,
        "tags": null,
        "distance_bonus": 0.6255
    },
    "score": 321.277,
    "applicable_weight": 350,
    "percentage": 91,
    "physical": 96,
    "distance_km": 120.2,
    "radius_km": 321
}
```

#### Hallazgo anterior a la pérdida (`fecha-anterior`)

El motor lo puntuaría alto, pero la preselección lo descarta: nadie encuentra un animal antes de que se pierda.

Momento: `2026-11-20T12:00:00-03:00`.

```json
{
    "left": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "lost_pet": {
            "status": "A",
            "lost_at": "2026-11-15",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.727,
                "lng": -58.395
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "P-1",
                "url": "https://ejemplo.org/casos/P-1"
            }
        }
    },
    "right": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "found_pet": {
            "status": "A",
            "found_at": "2026-11-10",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.733,
                "lng": -58.352
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "H-1",
                "url": "https://ejemplo.org/casos/H-1"
            }
        }
    }
}
```

```json
{
    "preselected": false,
    "excluded_by": "fecha",
    "criteria": {
        "breed_id": null,
        "size": 1,
        "age": 1,
        "coat_colors": 1,
        "eyes_color": 1,
        "coat_length": 1,
        "tail_length": null,
        "neutered": 1,
        "collar": 1,
        "collar_color": 1,
        "idtag": 0.5,
        "tags": null,
        "distance_bonus": 0.9514
    },
    "score": 337.5696,
    "applicable_weight": 350,
    "percentage": 96,
    "physical": 96,
    "distance_km": 4,
    "radius_km": 82
}
```

#### Sexo opuesto (`sexo-opuesto`)

Macho contra hembra: la preselección lo descarta y el motor devuelve 0 sin evaluar criterios.

Momento: `2026-11-20T12:00:00-03:00`.

```json
{
    "left": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "M",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "lost_pet": {
            "status": "A",
            "lost_at": "2026-11-15",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.727,
                "lng": -58.395
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "P-1",
                "url": "https://ejemplo.org/casos/P-1"
            }
        }
    },
    "right": {
        "meidam_version": "0.3.0",
        "pet": {
            "species": "D",
            "gender": "F",
            "date_of_birth": "2021-03-01",
            "is_neutered": "Y",
            "size": 3,
            "coat_length": 1,
            "coat_color_1": "#654321",
            "coat_color_2": "#FFFFFF",
            "eyes_color": "#5A3C28",
            "collar": "Y",
            "collar_color": "#FF0000",
            "idtag": "N"
        },
        "found_pet": {
            "status": "A",
            "found_at": "2026-11-17",
            "location": {
                "country": "AR",
                "state": "Buenos Aires",
                "lat": -34.733,
                "lng": -58.352
            },
            "origin": {
                "publisher": "ejemplo.org",
                "id": "H-1",
                "url": "https://ejemplo.org/casos/H-1"
            }
        }
    }
}
```

```json
{
    "preselected": false,
    "excluded_by": "sexo",
    "criteria": [],
    "score": 0,
    "applicable_weight": 535,
    "percentage": 0,
    "physical": 0,
    "distance_km": 4,
    "radius_km": 82
}
```

## Previsto

- Emparejamiento común: que las plataformas preseleccionen y puntúen los pares de la misma manera, tomando como referencia la preselección y el puntaje del anexo Comparación de casos.

## Historial de versiones

- **0.4.0** (2026-12-20): Directorio de plataformas (opcional): /.well-known/meidam-directory.json y directory_url en el descubrimiento.
- **0.3.0** (2026-12-01): Publicación de casos encontrados (opcional): POST /cases, GET y DELETE /cases/inbound/{id}, permiso cases:write, capabilities en el descubrimiento y el error rejected-case.
- **0.2.0** (2026-11-30): Anexo Comparación de casos (informativo) y campo engine en los resultados de búsqueda.
- **0.1.0** (2026-11-20): Borrador inicial: descubrimiento, casos, cambios, fotos, búsqueda y coincidencias.
