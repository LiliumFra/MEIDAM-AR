# Consumir una página de cambios · Intercambio 0.3.0

`exchange-changes.mjs` ilustra cómo aplicar una página de
[GET /meidam/v1/changes](../dist/exchange/0.3.0/README.md#get-meidamv1changes--seguir-los-cambios)
de un socio, usando el cursor opaco con el que se pidió. El ejemplo no hace
solicitudes de red y presupone documentos ya validados.

Después de aplicar toda la página, guardar **juntos** el nuevo cursor y la
copia de los casos en una sola transacción. No guardar nada si un cambio no
pudo aplicarse. Si el cursor ya avanzó, no aplicar la respuesta atrasada.
Un caso cerrado conserva su estado; un `delete` retira la copia.

El protocolo pide borrar las copias retiradas dentro de 24 horas. El
ejemplo solo retira el registro en memoria: no administra almacenamiento
durable, fotos, cachés ni índices. Tampoco deduce un orden global entre
socios o entre respuestas recuperadas después de un cursor vencido. Un
cursor vencido requiere reiniciar la consulta y reconciliar antes de
reexponer casos retirados; no tomar una página vacía como baja masiva.

    node --test tests/exchange-changes.test.mjs
