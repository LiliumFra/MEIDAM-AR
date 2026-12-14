# Consultar casos por identificador

Ejemplo no normativo para [MEIDAM-AR Intercambio 0.3.0](../../dist/exchange/0.3.0/README.md).
`GET /cases?ids=…` admite hasta 50 identificadores separados por comas y excluye los otros filtros de casos.

`consultasPorId(ids)` recibe los `origin.id` de **un solo publicador** y devuelve rutas para enviar únicamente a ese origen. Mantiene los IDs exactos; elimina repeticiones sin reordenarlos. Ante un ID inválido no devuelve un plan parcial. Una lista vacía no genera ninguna consulta.

El ejemplo no realiza peticiones ni gestiona credenciales, paginación o bajas. La ausencia de un ID en una respuesta no prueba el retiro de un caso.

```sh
node --test examples/intercambio-0.3.0/consultas-por-id.test.mjs
```
