# Descubrir una plataforma y solicitar acceso

Ejemplo no normativo del directorio opcional de [Intercambio 0.4.0](../dist/exchange/0.4.0/README.md). El directorio ayuda a conocer otras plataformas. No es una autoridad de acceso ni un intermediario para el intercambio de casos.

## Ejemplo: Arvisik descubre a PatitasMap

Los dominios de este ejemplo son ficticios. Arvisik y PatitasMap tienen cada una un vínculo con Misión Mascota. Eso no implica que estén autorizadas a comunicarse entre sí ni que alguna figure en el directorio.

1. **Importar.** Arvisik ya conoce el origen `misionmascota.example`. Lee su ficha pública en `/.well-known/meidam.json` y sigue el `directory_url` HTTPS del mismo origen, si está presente. Si falta el enlace, ese origen no anuncia un directorio. En el ejemplo, Misión Mascota lista `patitasmap.example` porque PatitasMap aceptó figurar.
2. **Verificar.** Arvisik consulta únicamente `https://patitasmap.example/.well-known/meidam.json`, sin credenciales ni redirecciones a otro origen, con límites de tiempo, tamaño y cantidad. Comprueba que `publisher` coincida con `patitasmap.example` y que exista al menos una versión común en **cada** lista: `protocol_versions` y `meidam_versions`. Por ejemplo, Arvisik admite Intercambio `0.4.0` y `0.3.0`; PatitasMap admite `0.3.0`; ambas admiten el modelo de datos `0.3.0`. Pueden comunicarse usando Intercambio `0.3.0` si luego se autoriza el acceso. PatitasMap no necesita publicar su propio directorio para que Arvisik la encuentre.
3. **Solicitar acceso.** La interfaz de Arvisik puede mostrar **«Compatible · sin acceso»** y ofrecer **«Solicitar acceso»** mediante el `keys_url` de la ficha verificada de PatitasMap. PatitasMap decide si emite una clave directa para Arvisik y con qué permisos. Arvisik no reutiliza ni reenvía las claves de su vínculo con Misión Mascota. Si PatitasMap también quiere consultar a Arvisik, solicita acceso en el sentido inverso: el permiso anterior no es recíproco.

Una ficha no disponible o sin versiones comunes no debe mostrarse como compatible. La importación no recorre directorios de plataformas descubiertas, no concede permisos y no inicia por sí sola un intercambio.

## Prueba de aceptación con dos implementaciones

Usar un directorio de prueba y dos implementaciones de Intercambio, con dominios de ensayo, claves exclusivas de prueba y sin datos reales. La fuente del directorio puede ser un servidor de pruebas; no necesita actuar como una tercera implementación de Intercambio.

| Paso | Resultado esperado |
| --- | --- |
| Publicar a PatitasMap en el directorio de prueba con su aceptación. Desde Arvisik, importar la lista y leer su ficha sin enviar `Authorization`. | Arvisik muestra a PatitasMap como compatible y sin acceso. No solicita casos, credenciales ni un segundo directorio al importar. |
| Con la misma lista, devolver una ficha cuyo `publisher` no coincide, o sin coincidencia en uno de los dos ejes de versión. Probar ambos ejes por separado. | Ninguno de estos casos aparece como compatible. |
| Antes de emitir claves, intentar una lectura de prueba en PatitasMap desde Arvisik. | La lectura no está autorizada y no devuelve casos. |
| Emitir en PatitasMap una clave de prueba para Arvisik con `cases:read`; repetir solo la lectura con esa clave. Intentar también la lectura inversa, sin clave para ese sentido. | La lectura Arvisik → PatitasMap funciona; PatitasMap → Arvisik sigue sin acceso. |
| Autorizar el sentido inverso por separado y repetir su lectura. | Ahora funcionan ambas direcciones, cada una con su propia autorización. |

Estas comprobaciones no agregan endpoints ni permisos al protocolo. No prueban seguimiento, replicación de casos ni funcionamiento en instalaciones reales.
