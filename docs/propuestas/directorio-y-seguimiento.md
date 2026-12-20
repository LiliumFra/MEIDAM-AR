# Directorio de plataformas y seguimiento de casos

**Estado:** propuesta no normativa. No modifica Intercambio 0.3.0 ni asigna una versión nueva. Los términos «debe» y «no debe» de este documento son requisitos propuestos, no obligaciones vigentes adicionales.

## 1. Descubrimiento entre plataformas

En [Intercambio 0.3.0](../../dist/exchange/0.3.0/README.md), `GET /.well-known/meidam.json` ya dice **quién es la plataforma consultada**. Este borrador agrega cómo encontrar **otras plataformas** desde una plataforma conocida. Encontrar una plataforma, verificar su ficha y obtener autorización para intercambiar son tres decisiones distintas.

### Primera etapa: directorio estático optativo

- Cada operador participante puede publicar una lista corta de plataformas que conoce y que aceptaron figurar. No hace falta un registro nacional único ni replicar todas las listas.
- Publicar solo dominios públicos y sus fichas de descubrimiento, sin claves, datos de casos, correos personales ni permisos concedidos. La lista no garantiza disponibilidad, compatibilidad efectiva ni autorización.
- Como extensión futura: una URL de directorio opcional publicada en la ficha de descubrimiento de una versión posterior, con esquema propio. Esa URL debe quedar en el mismo origen HTTPS de la ficha. Mientras no se acuerde la extensión, la lista puede publicarse y consultarse por separado, sin modificar la ficha de 0.3.0 ni asumir que los clientes antiguos reconocen nuevos campos.
- Boceto de formato, **no esquema aprobado**:

```json
{
  "directory_version": "1",
  "publishers": ["plataforma-a.example", "plataforma-b.example"]
}
```

### Validación e incorporación

1. A partir de un dominio recomendado, normalizar el host, rechazar entradas que no sean dominios públicos HTTPS y consultar solo su ruta de descubrimiento estándar. Limitar tamaño, cantidad de consultas y tiempo; no seguir redirecciones a otro origen ni enviar credenciales durante el descubrimiento. En esta etapa, no recorrer directorios recursivamente.
2. La ficha remota, no la lista, declara su identidad y capacidades: `publisher` debe coincidir con el host que sirve la ficha. Debe existir compatibilidad tanto en versiones del intercambio como en las de datos. No agregar como confiable automáticamente.
3. Antes de intercambiar, un operador revisa el dominio y el destino, solicita una clave por el canal anunciado y verifica los permisos concedidos. Anunciar `cases:write` no significa que una clave lo tenga: sin autorización para ese destino no se envían casos. La clave de una plataforma no se reutiliza en otra.
4. Si una ficha falla, se vuelve incompatible o cambia de destino, se marca pendiente de verificar y no se habilitan envíos nuevos automáticamente. Que un dominio salga del directorio no equivale a retirar sus casos ni autoriza a redistribuirlos.

## 2. Seguimiento de casos compartidos

Usar la identidad del caso de origen (`origin.publisher`, `origin.id`) para relacionar actualizaciones y conservar el enlace `origin.url`. Un reporte independiente de otra plataforma no es la misma copia. Mantener separadas estas tres cosas:

| Dimensión | Qué se muestra o aplica |
|---|---|
| Estado del caso en origen | Mostrar el estado explícito del origen. `A` activo, `R` reunido, `E` expirado y `U` no contactable no significan lo mismo. Solo el origen confirma un reencuentro; no inferirlo de silencio, ausencia de respuesta, una coincidencia o un fallo de red. |
| Visibilidad de la copia | Un cierre explícito actualiza el estado de la copia y la saca de búsquedas activas. Un retiro explícito es distinto del cierre: dejar de mostrar la copia y eliminarla conforme a 0.3.0. Si se recibió un cambio `delete` o 410, la copia se borra dentro de 24 horas; las copias sin actualizar se descartan a los 180 días. Para los envíos autorizados, el origen usa `DELETE /cases/inbound/{id}` dentro del plazo de 0.3.0 cuando se solicita el retiro o cesa el intercambio. |
| Frescura y confirmación | Registrar localmente por separado cuándo se consultó el origen y cuándo el responsable confirmó que sigue buscando, si se conoce. Una sincronización exitosa no renueva un caso ni prueba que alguien respondió. En un corte de comunicación, mostrar la última actualización disponible sin cerrar el caso por cuenta propia. |

- Usar el canal acordado para seguir la copia: cambios autorizados en `GET /changes`, o actualización y retiro en el circuito `cases:write`. Los estados administrativos de recepción, publicación y retiro de una copia no son estados del animal. Una respuesta tardía no debe reactivar automáticamente un caso o una copia retirados.
- Recordatorios en la plataforma de origen: ofrecer «¿Sigue la búsqueda?» y opciones de actualizar o cerrar. Mantener frecuencia y canal como políticas de cada plataforma; esta primera etapa no intercambia historial de recordatorios, respuestas, datos de contacto ni motivos privados. La ausencia de respuesta no autoriza a declarar un desenlace.
- La copia conserva la atribución y el enlace al origen. No ofrecer un contacto sustituto para una copia recibida por escritura ni reenviarla a terceros. El directorio no es un relé de casos.

## 3. Criterios de aceptación para una primera prueba entre dos plataformas

| Caso | Resultado esperado |
|---|---|
| A declara B y la ficha de B es válida y compatible | B aparece como descubierta; no se habilita un envío sin clave y permiso de B. |
| El directorio incluye duplicados, un dominio inválido o una identidad que no coincide | No se incorporan entradas inválidas ni se envían credenciales. |
| Se consulta con éxito pero nadie confirmó que sigue buscando | Cambia la última sincronización; no cambia la confirmación del responsable. |
| El origen pasa de `A` a `R` | La copia refleja el reencuentro, deja de participar en búsquedas activas y no se confunde el cierre con retiro. |
| Se recibe retiro y luego llega una respuesta anterior | No se vuelve a mostrar la copia; se respeta el plazo de eliminación. |
| Se corta el servicio del origen o deja de figurar en una lista | No se declara reencuentro ni se activa otro destino por defecto. |

Antes de normalizar esta extensión, acordar con mantenedores el nombre del enlace, el esquema de directorio, los criterios de incorporación y el resultado de la prueba con dos implementaciones. El piloto no requiere nuevas claves compartidas, endpoints de seguimiento ni cambios a las versiones congeladas.
