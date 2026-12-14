import assert from 'node:assert/strict';
import {test} from 'node:test';
import {consultasPorId} from './consultas-por-id.mjs';

const parse = (path) => new URL(path, 'https://publicador.example');
const idsOf = (path) => parse(path).searchParams.get('ids').split(',');

test('agrupa de a 50 sin combinar filtros y conserva el orden', () => {
  for (const size of [1, 49, 50, 51, 100, 101]) {
    const ids = Array.from({length: size}, (_, i) => `caso-${i}`);
    const queries = consultasPorId(ids);
    assert.equal(queries.length, Math.ceil(size / 50));
    assert.deepEqual(queries.flatMap(idsOf), ids);
    for (const path of queries) {
      assert.equal(parse(path).pathname, '/meidam/v1/cases');
      assert.deepEqual([...parse(path).searchParams.keys()], ['ids']);
      assert.ok(idsOf(path).length <= 50);
    }
  }
});

test('conserva los IDs opacos y codifica el valor una sola vez', () => {
  const ids = [' a +&b# ', 'https://origen.example/a?x=1', '%2C', 'ñ', 'n\u0303',
    '🐾'.repeat(255), '/punto', '0'];
  assert.deepEqual(consultasPorId([...ids, 'ñ']).flatMap(idsOf), ids);
  assert.match(consultasPorId(['%2C'])[0], /%252C$/);
});

test('la lista vacía no abre una consulta general y los IDs inválidos detienen el plan', () => {
  assert.deepEqual(consultasPorId([]), []);
  for (const id of ['', ',', 'a,b', '\uD800', '\uDC00', '🐾'.repeat(256), null, 0]) {
    const firstBatch = Array.from({length: 50}, (_, i) => `case-${i}`);
    assert.throws(() => consultasPorId([...firstBatch, id]), TypeError);
  }
  assert.throws(() => consultasPorId('caso-1'), TypeError);
  assert.throws(() => consultasPorId(Array(1)), TypeError);
});
