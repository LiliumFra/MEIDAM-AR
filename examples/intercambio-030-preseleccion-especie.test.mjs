import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';

// Ejemplo no normativo de preselección para POST /search (Intercambio 0.3.0).
// Los demás límites de elegibilidad, privacidad y puntaje se aplican aparte.
function candidatosDeMismaEspecie(consulta, candidatos) {
  const especie = consulta?.pet?.species;
  if (especie !== 'D' && especie !== 'C') return null;
  return candidatos.filter(candidato => candidato?.pet?.species === especie);
}

const dado = (id, species, gender) => ({ id, pet: { species, gender } });

test('usa exactamente los códigos de especie del estándar de datos 0.3.0', () => {
  const source = JSON.parse(readFileSync(new URL('../standard/0.3.0.json', import.meta.url)));
  const pet = Object.values(source).flatMap(value => Array.isArray(value) ? value : [])
    .find(entity => entity?.key === 'pet');
  const field = pet.groups.flatMap(group => group.fields).find(field => field.name === 'species');
  assert.deepEqual(new Set(field.values.map(value => value.code)), new Set(['D', 'C']));
  for (const invalida of [undefined, null, '', 'd', 'C ', 'perro', 'H', 0]) {
    assert.equal(candidatosDeMismaEspecie(dado('consulta', invalida), []), null);
  }
});

test('separa perros y gatos, sin inferir especie ni filtrar por sexo en este paso', () => {
  const d1 = dado('perro-1', 'D', 'F');
  const g1 = dado('gato-1', 'C', 'U');
  const d2 = dado('perro-2', 'D', 'M');
  const sinDato = { id: 'sin-dato', pet: {} };
  const candidatos = [d1, g1, sinDato, dado('inválido', 'd'), d2];
  assert.deepEqual(candidatosDeMismaEspecie(dado('consulta', 'D', 'M'), candidatos), [d1, d2]);
  assert.deepEqual(candidatosDeMismaEspecie(dado('consulta', 'C'), candidatos), [g1]);
  assert.deepEqual(candidatosDeMismaEspecie(dado('consulta', 'C'), [d1]), []);
});
