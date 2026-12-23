# Directorio 0.4.0: validación y recuperación

Criterios de implementación y pruebas de aceptación del borrador de [Intercambio 0.4.0](../exchange/0.4.0.json). Complementa el directorio propuesto en [#15](https://github.com/protocolo-mascotas-argentina/MEIDAM-AR/pull/15); no agrega endpoints, autenticación de directorios, intercambio de casos, seguimiento de casos, ni una dependencia de software.

## Separar las decisiones

El consumidor conserva por separado, para cada host, las fuentes que lo listaron, el resultado de la última comprobación de su ficha y su vigencia, las dos intersecciones de versiones y la autorización explícita en cada sentido. Una entrada de otra fuente no modifica la identidad ni la autorización existente.

| Estado del descubrimiento | Qué puede mostrar una interfaz |
| --- | --- |
| Listado por una fuente verificada, ficha aún no comprobada | Encontrada · pendiente de verificar |
| Ficha correcta y versiones comunes en ambos ejes | Compatible · sin acceso, salvo autorización independiente |
| Ficha correcta sin intersección en algún eje | Sin versión compatible |
| Ficha inválida o identidad discordante | Identidad no verificada |
| Consulta fallida o ficha caducada | No comprobada actualmente; última comprobación fechada |
| Ya no figura en un directorio válido | No figura en esa fuente; otras observaciones intactas |

Estos estados son locales, no valores nuevos del JSON intercambiado. La ausencia de una entrada, la indisponibilidad temporal, la compatibilidad y la revocación de una clave no son el mismo evento.

## Matriz de pruebas para dos implementaciones

Usar exclusivamente hosts ficticios bajo `.example`, resoluciones DNS controladas, certificados y respuestas simuladas. No llamar a redes privadas ni usar claves o casos reales. Las pruebas de transporte enumeradas a continuación son criterios de aceptación, no una implementación ejecutada por este repositorio.

| Grupo | Entrada/condición de prueba | Resultado esperado |
| --- | --- | --- |
| Origen | Ficha de `directorio.example` anuncia `https://directorio.example:443/directory.json` | El origen HTTPS efectivo coincide; se puede consultar el archivo. |
| Origen | Mismo nombre con puerto distinto, HTTP, subdominio, URL con usuario/contraseña, fragmento o autoridad engañosa | No se consulta el directorio; no se adivina un origen. |
| Identidad | `publisher` del directorio no coincide con el de la ficha del servidor conocido | No se importa la instantánea. |
| Identidad | La ficha de `plataforma-a.example` declara `plataforma-b.example` | No se verifica esa entrada; no se reasigna la identidad. |
| Identidad | CNAME válido hacia otro nombre; certificado válido para el nombre solicitado | Puede servir el recurso, pero el nombre solicitado sigue siendo la identidad, no el alias de infraestructura. |
| Red | Resolución local, privada, link-local, loopback IPv4/IPv6 o dirección no pública incrustada | No se inicia la conexión. |
| Red | DNS primero público y destino efectivo luego no público | Se cancela antes de enviar la petición. |
| Red | Redirección a otro origen o a HTTP | Se cancela; no se envían credenciales. Un salto permitido dentro del origen se vuelve a comprobar. |
| Red | TLS no verificable, timeout o respuesta demasiado grande tras descompresión | Consulta fallida, ninguna importación parcial. |
| Red | Directorio de un host listado anuncia otro directorio | No se sigue automáticamente. |
| JSON | Cuerpo válido y completo de tipo `application/json` con formato 1 | Validar e importar de forma atómica. |
| JSON | JSON truncado, dos objetos concatenados, clave repetida o UTF-8 inválido | Rechazar; el resultado no se interpreta como lista vacía. |
| JSON | Versión de directorio desconocida, tipo de contenido inesperado, sin campos obligatorios | Rechazar esa representación sin reemplazar la anterior. |
| JSON | Campo adicional desconocido | Ignorarlo sin conceder permisos o seguir enlaces. |
| Límites | Número de entradas o concurrencia exceden presupuesto local | Posponer o rechazar la actualización completa; no aceptar un prefijo como lista completa. |
| Caché | 200 correcto con lista vacía | Sustituir solo las observaciones de esa fuente. |
| Caché | 304 con validador de representación ya comprobada | Reutilizarla conforme a las reglas de caché; no interpretar como lista vacía. |
| Caché | 304 sin cuerpo validado previo, o validador de otra URL/variante | No importar ni confirmar una lista. |
| Caché | Timeout, 404, 429, 503 o respuesta parcial tras última lista válida | Mostrar última observación como no confirmada actualmente, sin inferir baja o revocación. |
| Caché | Misma lista desde dos directorios; solo uno elimina un host en una actualización válida | Retirar únicamente la observación de esa fuente. |
| Caché | `updated_at` anterior, equivalente con otro offset o futuro | No usarlo solo para decidir frescura, identidad ni baja; distinguir fecha declarada de comprobación. |
| Reintentos | 429/503 con `Retry-After` válido por encima del presupuesto, o en fecha HTTP futura | Posponer; no acortar la espera para generar otra ráfaga. |
| Versiones | Intercambio común, datos incompatibles (y al revés) | No mostrar compatibilidad; comparar los dos ejes exactos. |
| Versiones | Ficha 0.3.0 válida sin campo `directory_url`; coincide en ambos ejes | Compatible cuando corresponda; publicar directorio no es condición para aparecer en otro. |
| Autorización | Dos plataformas descubiertas y compatibles; ninguna tiene clave aprobada de la otra | Sin acceso; no se envía ninguna clave ni se consultan casos como parte del descubrimiento. |
| Autorización | Un destino anuncia `keys_url` o `base_url` en otro origen | No se sigue como parte de la importación ni se transfiere una credencial; evaluar explícitamente antes del uso. |

La retirada de una plataforma de un directorio no afecta datos de casos o credenciales. La actualización del directorio y la autorización son procesos diferentes.

## Verificación reproducible de los esquemas

Las [23 fixtures de datos](../tests/fixtures/discovery-040.json) comprueban sintaxis y compatibilidad de los esquemas fuente, incluyendo la ficha 0.3.0 sin el campo opcional. Ejecutar en un entorno de pruebas Python con `jsonschema[format]` (no es dependencia del protocolo):

```bash
python -m pip install 'jsonschema[format]==4.26.0'
python tests/check-discovery-040.py
bash scripts/check.sh
bash tests/check-immutability.sh
```

El esquema no prueba DNS, TLS, origen efectivo, límites, cache ni concesión de acceso. Ningún resultado de esquema reemplaza las pruebas de la matriz entre implementaciones. Los mantenedores regeneran `dist/` a partir de la fuente según [CONTRIBUTING.md](../CONTRIBUTING.md); no se editan manualmente versiones generadas o publicadas.

## Fundamento técnico y alcance

- [RFC 3986, autoridad de URI](https://www.rfc-editor.org/rfc/rfc3986.html#section-3.2) y [WHATWG URL, origen](https://url.spec.whatwg.org/#origin): analizar componentes y comparar origen efectivo en lugar de coincidencia parcial de cadenas.
- [RFC 5890, etiquetas internacionalizadas](https://www.rfc-editor.org/rfc/rfc5890.html#section-2.3.2) y las [recomendaciones OWASP sobre solicitudes del servidor](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html): separar sintaxis de hostname, resolución y conexión; no aceptar direcciones no públicas por su apariencia.
- [RFC 8259, objetos JSON](https://www.rfc-editor.org/rfc/rfc8259.html#section-4) y [RFC 9110, tipo de representación](https://www.rfc-editor.org/rfc/rfc9110.html#section-8.3): evitar interpretaciones distintas de miembros repetidos y no asumir que cualquier contenido JSON es el esquema esperado.
- [RFC 9110, peticiones condicionales y Retry-After](https://www.rfc-editor.org/rfc/rfc9110.html#section-13), [RFC 9111, caché HTTP](https://www.rfc-editor.org/rfc/rfc9111.html) y [RFC 2308, caché DNS negativa](https://www.rfc-editor.org/rfc/rfc2308.html): mantener vigencia, ausencia y error como hechos separados; no introducir una cabecera obligatoria nueva.
- [RFC 3339, fechas y offsets](https://www.rfc-editor.org/rfc/rfc3339.html#section-4) actualizado por [RFC 9557](https://www.rfc-editor.org/rfc/rfc9557.html#section-2): el instante de actualización declarado no dice cuándo se obtuvo ni valida la caché.
- [RFC 9457, problemas HTTP](https://www.rfc-editor.org/rfc/rfc9457.html) y [OWASP, registros](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html): en diagnósticos locales conservar estado de solicitud, origen y causa acotada sin credenciales, cookies, cuerpos crudos ni datos personales.

Se dejan fuera de 0.4.0 propuestas sobre paginación de casos, sincronización, reintentos de escrituras, retirada de fotos, similitud, coordenadas, contacto protegido, auditoría de revelación y seguimiento. Son cambios distintos al descubrimiento; las propuestas existentes de esos temas se revisan por separado.
