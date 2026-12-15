# MEIDAM-AR: contacto protegido en la plataforma de origen

**Borrador v2 para revisión.** No cambia Intercambio 0.3.0, sus esquemas, permisos, rutas ni plazos. No prescribe lenguaje, base de datos ni proveedor de identidad. Las reglas siguientes son condiciones para ofrecer esta función, no requisitos retroactivos del protocolo.

## Decisión

**Primera etapa: avisos privados, sin revelar datos de contacto.** Desde la copia del caso, la persona abre `origin.url`, verifica su cuenta en el sitio de origen y puede informar un avistamiento, un hallazgo o pedir coordinar una devolución. El origen pone el aviso a disposición de quien gestiona el caso. Esa persona puede responder por el mismo medio, bloquear o denunciar. Si el origen aún no ofrece esta función, el receptor conserva el enlace a la ficha; no simula una vía de contacto ni publica un número por su cuenta.

**Segunda etapa, solo si se demuestra que hace falta:** permitir revelar excepcionalmente un canal concreto, por decisión explícita de su titular. No se incluye en el primer piloto. Ni aceptar el intercambio ni poder recibir avisos equivale a autorizar que se revele el teléfono o el correo.

El reenvío privado reduce la exposición; la revelación, aun auditada, no evita que alguien copie el dato. Se descarta una API federada de contactos: añadiría copias y responsabilidades y sería incompatible con 0.3.0 si transportara el dato.

## 1. Qué viaja y quién decide

- **Plataforma receptora:** identifica el origen y enlaza a `origin.url`. No recibe, reconstruye ni redistribuye datos de contacto, permisos de acceso ni bitácoras. El enlace apunta a la ficha, no contiene identificadores de sesión, permisos ni datos personales. No abre el contacto en una vista de terceros.
- **Plataforma de origen:** verifica la cuenta, comprueba si el caso admite contacto, aplica los límites, transmite el aviso y mantiene la auditoría privada. Puede usar sus mecanismos de verificación, sin exigir un inicio de sesión federado. La clave del intercambio no identifica a una persona ni habilita contacto.
- **Titular del canal o representante autorizado:** controla los permisos para un caso. Puede habilitar avisos, pausar las solicitudes y revocar permisos que aún no se hayan consumido. El operador no suple su autorización para revelar el dato.

## 2. Avisos privados: flujo mínimo

1. La persona inicia una solicitud en origen y elige un motivo concreto: `sighting` (avistamiento), `animal_found` (hallazgo), `return_coordination` (coordinar devolución). La lista es inicial y no añade valores al esquema de intercambio.
2. El origen verifica cuenta, caso vigente, preferencias y límites por cuenta y caso. Al inicio conviene no admitir adjuntos ni convertir enlaces del texto en vínculos activos. El mensaje opcional queda en un espacio privado y moderable, separado de la bitácora.
3. El origen registra la decisión y guarda el aviso de forma durable antes de confirmar su aceptación. Un reintento de la misma solicitud no crea un segundo aviso. Si el caso se cierra o el contacto se desactiva antes de poner el aviso a disposición, el envío pendiente se cancela.
4. Confirmar «Aviso recibido» no significa «La familia lo leyó». Si se envía una notificación externa, debe ser genérica y llevar a la vista autenticada. No incluye mensaje, ubicación ni datos del remitente. Si el aviso quedó disponible en la bandeja pero falló la notificación, no debe duplicarse el aviso.

El flujo debe ser utilizable desde celular, sin exigir una aplicación instalada ni exponer el contacto de ninguna de las partes. Ante denegaciones, la respuesta visible no distingue entre caso no disponible, bloqueo del solicitante o falta de permiso cuando esa diferencia revelaría información privada.

## 3. Revelación excepcional: condiciones mínimas

- El titular aprueba **un caso, una cuenta destinataria, un propósito y una versión de un solo canal**. Cambiar el canal, cerrar o retirar el caso, bloquear la cuenta o retirar el consentimiento invalida toda autorización pendiente afectada.
- Una autorización nace `pendiente`; solo puede pasar a `consumida`, `revocada` o `vencida`. La aprobación por sí sola no entrega el dato. La sesión debe ser individual, estar vigente y corresponder exactamente a la persona autorizada.
- La validación final, el consumo y el registro durable de la decisión deben quedar en una sola operación auditable. Consumo y revocación deben tener un orden verificable: **si la revocación se confirma primero, no hay entrega**. Si el consumo ya quedó confirmado, no se promete recuperar el dato. Dos solicitudes concurrentes no pueden consumir la misma autorización.
- Si no se puede registrar la decisión, no se devuelve el dato. Si la autorización quedó consumida pero la respuesta se interrumpe, **no se reabre ni se reenvía**; el estado es entrega no confirmada. Una nueva entrega exige otra aprobación.
- Mostrar el dato solo en origen, por HTTPS, después de una acción explícita. Las páginas abiertas por una vista previa o una navegación de lectura no consumen permisos. Aplicar `Cache-Control: no-store`; excluir la respuesta de cachés de aplicación, service workers, analítica, grabación de sesiones, mensajes de error y registros de respuestas. `no-store` no impide una captura ni una copia manual.

## 4. Qué deja asentado la auditoría

Guardar **qué ocurrió, cuándo, para qué caso, a qué cuenta y por qué motivo**. Para una revelación, añadir tipo de canal, referencia opaca de su versión, referencia no reutilizable de la autorización y referencia de quien la aprobó. Los avisos privados no requieren registrar la referencia al teléfono o correo de notificación.

| Evento conceptual | Qué acredita | Qué no acredita |
| --- | --- | --- |
| `request_accepted` / `request_denied` | Se tomó una decisión sobre una solicitud. | Que se envió un aviso. |
| `relay_available` / `relay_canceled` | El aviso quedó disponible en origen o se canceló. | Que la familia lo leyó. |
| `disclosure_granted` / `disclosure_revoked` | Se autorizó o revocó un permiso concreto. | Que el contacto se mostró. |
| `disclosure_consumed` | Se validó y consumió el permiso y se autorizó una respuesta. | Que la persona recibió, leyó o copió el dato. |

No guardar teléfonos, correos, cuerpos de mensajes, credenciales, permisos reutilizables ni un hash directo de un teléfono o correo. Proteger también los identificadores internos: acceso por rol, registro de consultas administrativas, protección contra modificaciones y eliminación al vencer el plazo. La vista de la familia debe mostrar una explicación útil, sin abrir el historial completo ni exponer los identificadores internos de otras personas.

Los intentos denegados forman parte de la trazabilidad, sin obligar a almacenar indefinidamente cada solicitud automatizada anónima: aplicar límites y registrar agregados de abuso fuera de la bitácora personal. El plazo de auditoría debe acordarse con justificación separada; **180 días de retención de copias no son 180 días de auditoría**.

## 5. Criterios de aceptación del borrador

| Caso de prueba | Resultado exigido |
| --- | --- |
| Se consulta la API, copia, foto, búsqueda o vista previa. | Solo información interoperable y enlace a origen; ningún canal personal ni permiso. |
| Se envía el mismo aviso dos veces por un reintento. | Un aviso disponible; ninguna notificación duplicada por ese reintento. |
| Se deshabilita el contacto antes de hacer disponible un aviso pendiente. | El aviso no se entrega y la cancelación se distingue de una lectura. |
| Se concede el permiso, pero se utiliza con otra cuenta, caso o versión del canal. | No hay revelación; la respuesta no expone el motivo privado. |
| Se intenta consumir el mismo permiso dos veces en paralelo. | A lo sumo una respuesta con el dato y un solo consumo durable. |
| La revocación se confirma antes del consumo. | No sale ningún dato. Si el consumo se confirmó primero, no se promete reversión. |
| Falla la bitácora o se interrumpe una respuesta ya consumida. | Sin registro durable no hay dato; una interrupción posterior no habilita un reintento de revelación. |
| Se revisan URLs, logs, notificaciones, exportaciones y cachés. | No contienen el dato ni la credencial de acceso. |
| La plataforma de origen no ofrece el nuevo flujo. | El enlace sigue siendo válido y no se inventa un canal alternativo. |

## Piloto y decisiones abiertas

Probar primero un flujo de avistamiento y hallazgo con datos ficticios, desde dos plataformas y en celular. Medir solicitudes aceptadas, avisos puestos a disposición, respuestas, bloqueos y reportes como agregados sin datos de contacto. Revisar fricción y abuso antes de decidir si vale la pena habilitar revelación. Quedan por acordar el nivel de verificación suficiente, límites, caducidad, retención y revisión de incidentes. La prueba no requiere migrar datos ni publicar una nueva versión del estándar.

## Referencias

- [MEIDAM-AR Intercambio 0.3.0, obligaciones 2, 8 y 12](https://github.com/protocolo-mascotas-argentina/MEIDAM-AR/blob/06fdf655b818caeb16aafa9de6fa6f2cafbea2b4/exchange/0.3.0.json): no transmitir contactos, identificar el origen y no ofrecer un contacto propio para casos recibidos por `cases:write`.
- [OWASP: autorización](https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html) y [registro de eventos](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html): referencias de diseño, no requisitos actuales de MEIDAM-AR.
- [RFC 9111 §5.2.2.5: no-store](https://www.rfc-editor.org/rfc/rfc9111.html#section-5.2.2.5): control de caché, no garantía de privacidad absoluta.
