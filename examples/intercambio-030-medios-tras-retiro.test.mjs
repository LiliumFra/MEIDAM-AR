// Ejemplo no normativo de Intercambio 0.3.0, sin red ni persistencia.
// Recibe orígenes y respuestas ya validados por el cliente.
import assert from 'node:assert/strict';
import {test} from 'node:test';

const key = ({publisher, id}) => JSON.stringify([publisher, id]);

function mirror() {
  const cases = new Map();

  return {
    acceptCase(origin) {
      cases.set(key(origin), {photos: []});
    },

    beginMediaRead(origin) {
      const id = key(origin);
      const requested = cases.get(id);
      if (!requested) return null;

      return ({status, photos}) => {
        // Una respuesta en tránsito no puede volver a poblar una copia retirada.
        if (cases.get(id) !== requested) return 'ignorada';
        if (status === 410) {
          cases.delete(id);
          return 'retirada';
        }
        if (status !== 200) return 'ignorada';
        requested.photos = [...photos];
        return 'aplicada';
      };
    },

    withdraw(origin) {
      return cases.delete(key(origin));
    },

    media(origin) {
      return cases.has(key(origin)) ? [...cases.get(key(origin)).photos] : null;
    },
  };
}

const a = {publisher: 'a.example', id: '123'};
const b = {publisher: 'b.example', id: '123'};

test('una baja descarta las referencias al medio y una respuesta 200 tardía', () => {
  const local = mirror();
  local.acceptCase(a);
  local.acceptCase(b);
  assert.equal(local.beginMediaRead(a)({status: 200, photos: ['a-anterior']}), 'aplicada');
  assert.equal(local.beginMediaRead(b)({status: 200, photos: ['b-vigente']}), 'aplicada');
  const late = local.beginMediaRead(a);

  assert.equal(local.withdraw(a), true);
  assert.equal(late({status: 200, photos: ['a-tardía']}), 'ignorada');
  assert.equal(local.media(a), null);
  assert.equal(local.beginMediaRead(a), null);
  assert.deepEqual(local.media(b), ['b-vigente']);
});

test('solo una publicación válida posterior permite iniciar una nueva lectura', () => {
  const local = mirror();
  local.acceptCase(a);
  const before = local.beginMediaRead(a);

  local.withdraw(a);
  local.acceptCase(a);
  assert.equal(before({status: 200, photos: ['anterior']}), 'ignorada');
  assert.equal(local.beginMediaRead(a)({status: 200, photos: ['nueva']}), 'aplicada');
  assert.deepEqual(local.media(a), ['nueva']);
});

test('solo un 410 confirmado retira la copia asociada a la lectura', () => {
  const local = mirror();
  local.acceptCase(a);
  local.acceptCase(b);
  local.beginMediaRead(a)({status: 200, photos: ['a-vigente']});
  const late = local.beginMediaRead(a);

  for (const status of [401, 403, 404, 429, 503]) {
    assert.equal(local.beginMediaRead(a)({status}), 'ignorada');
    assert.deepEqual(local.media(a), ['a-vigente']);
  }
  assert.equal(local.beginMediaRead(a)({status: 410}), 'retirada');
  assert.equal(local.media(a), null);
  assert.equal(late({status: 200, photos: ['a-tardía']}), 'ignorada');
  assert.deepEqual(local.media(b), []);
});
