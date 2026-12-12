import assert from 'node:assert/strict';
import test from 'node:test';
import { applyPage, emptyMirror } from '../examples/exchange-changes.mjs';

const origin = (publisher, id = '42') => ({ publisher, id });
const alpha = origin('alfa.example');
const beta = origin('beta.example');
const upsert = (o, status = 'A') => ({
  event: 'upsert',
  origin: o,
  document: { meidam_version: '0.3.0', found_pet: { origin: o, status } },
});
const remove = (o) => ({ event: 'delete', origin: o });
const page = (next_cursor, ...changes) => ({ changes, next_cursor });

test('usa el par origen e identificador; el retiro no borra otro origen', () => {
  const first = applyPage(emptyMirror(), null, page('a', upsert(alpha), upsert(beta)));
  const second = applyPage(first, 'a', page('b', remove(alpha)));
  assert.equal(first.cases.size, 2);
  assert.equal(second.cases.size, 1);
  assert.deepEqual([...second.cases.values()][0].found_pet.origin, beta);
  assert.equal(second.cursor, 'b');
});

test('un resultado atrasado se descarta antes de aplicar un alta antigua', () => {
  const received = applyPage(emptyMirror(), null, page('a', upsert(alpha)));
  const withdrawn = applyPage(received, 'a', page('b', remove(alpha)));
  assert.throws(() => applyPage(withdrawn, null, page('a', upsert(alpha))), /cursor anterior/);
  assert.equal(withdrawn.cases.size, 0);
  assert.equal(withdrawn.cursor, 'b');
});

test('un cierre no equivale a borrar la copia', () => {
  const first = applyPage(emptyMirror(), null, page('a', upsert(alpha)));
  const closed = applyPage(first, 'a', page('b', upsert(alpha, 'R')));
  assert.equal([...closed.cases.values()][0].found_pet.status, 'R');
});

test('una página vacía no borra casos ni cambia el cursor que se está consultando', () => {
  const first = applyPage(emptyMirror(), null, page('a', upsert(alpha)));
  assert.strictEqual(applyPage(first, 'a', page('a')), first);
  assert.strictEqual(applyPage(first, 'a', page(null)), first);
});

test('una página inválida no deja cambios parciales ni mueve el cursor', () => {
  const first = applyPage(emptyMirror(), null, page('a', upsert(alpha)));
  const wrong = { ...upsert(beta), origin: alpha };
  assert.throws(() => applyPage(first, 'a', page('b', remove(alpha), wrong)), /origen del documento/);
  assert.equal(first.cases.size, 1);
  assert.equal(first.cursor, 'a');
});

test('un cursor nuevo es opaco; no se ordena alfabéticamente', () => {
  const first = applyPage(emptyMirror(), null, page('z', upsert(alpha)));
  assert.equal(applyPage(first, 'z', page('a', remove(alpha))).cursor, 'a');
  assert.throws(() => applyPage(first, 'z', page('z', upsert(beta))), /no avanza/);
});

test('si una transacción no se guarda, puede reintentarse desde el cursor previo', () => {
  const first = applyPage(emptyMirror(), null, page('a', upsert(alpha)));
  const pending = page('b', remove(alpha));
  const discarded = applyPage(first, 'a', pending);
  const retried = applyPage(first, 'a', pending);
  assert.deepEqual(retried, discarded);
  assert.equal(first.cursor, 'a');
  assert.equal(first.cases.size, 1);
});
