# Conciliar el estado de un envío

En [Intercambio 0.3.0](../dist/exchange/0.3.0/README.md), el `202 received` de `POST /cases` confirma recepción, no visibilidad. Si se pierde la respuesta, el ejemplo recomienda consultar `GET /cases/inbound/{id}` antes de reintentar. Un POST repetido puede renovar la vigencia y también volver a poner en proceso un caso previamente retirado.

La consulta usa el identificador original. Un resultado de publicación exige un `200` que coincida en publicador e identificador, estado `published` y un enlace HTTPS con sintaxis válida. Esto confirma lo reportado por el receptor, no que el enlace haya sido comprobado públicamente. Una copia retenida, rechazada o retirada no equivale a publicada. Un 404 no es una orden de reenviar; un 429 indica esperar `Retry-After`. La decisión de un nuevo envío queda fuera del ejemplo.

```sh
node --test tests/conciliar-publicacion.test.mjs
```

La prueba usa resultados simulados. No hace solicitudes, no reintenta y no almacena ni modifica casos.
