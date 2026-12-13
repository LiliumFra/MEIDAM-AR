import assert from 'node:assert/strict';
import test from 'node:test';

// Filtro geográfico de POST /search descrito en el anexo C.
// Se presupone un par de coordenadas válido y que el consumidor
// ya calculó el recuadro y la distancia haversine.
function dentroDelRadio(incluidoEnRecuadro, distanciaKm) {
  if (
    incluidoEnRecuadro !== true ||
    !Number.isFinite(distanciaKm) ||
    distanciaKm < 0
  ) {
    return false;
  }
  const distanciaEnDecimas = Math.round(distanciaKm * 10);
  return distanciaEnDecimas <= 600;
}

test('compara la distancia redondeada al radio de 60 km', () => {
  for (const distancia of [0, 59.94, 59.99, 60, 60.01, 60.04, 60.049]) {
    assert.equal(dentroDelRadio(true, distancia), true, String(distancia));
  }
  for (const distancia of [60.051, 60.06, 61]) {
    assert.equal(dentroDelRadio(true, distancia), false, String(distancia));
  }
});

test('el recuadro también es obligatorio y una distancia ausente no vale cero', () => {
  for (const recuadro of [false, null, undefined, 1]) {
    assert.equal(dentroDelRadio(recuadro, 59.99), false);
  }
  for (const distancia of [null, undefined, '', '59.99', -1, Infinity, NaN]) {
    assert.equal(dentroDelRadio(true, distancia), false);
  }
});
