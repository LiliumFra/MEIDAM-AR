import assert from 'node:assert/strict';
import test from 'node:test';
import { shareLocation } from '../examples/share-location.mjs';

const sample = Object.freeze({
  country: 'AR', state: 'Jujuy', city: ' Perico ', lat: -24.381234,
  lng: -65.111739, street: 'Domicilio ilustrativo', postal_code: '0000', zone: 'Sector',
});
const consent = { consent: true };
const area = { consent: true, approximateArea: true };
const locality = { country: 'AR', state: 'Jujuy', city: 'Perico' };

test('sin consentimiento verificado no produce una ubicación', () => {
  assert.equal(shareLocation(sample), null);
  assert.equal(shareLocation(sample, { consent: 'true', approximateArea: true }), null);
});
test('por defecto comparte solo provincia y localidad', () => {
  assert.deepEqual(shareLocation(sample, consent), locality);
});
test('con decisión explícita redondea ambos ejes y no incluye domicilio', () => {
  assert.deepEqual(shareLocation(sample, area), { ...locality, lat: -24.381, lng: -65.112 });
  assert.equal(sample.lat, -24.381234);
});
test('par omitido, parcial o inválido nunca se convierte en marcador', () => {
  for (const lat of [null, undefined, NaN, Infinity, -91, '0']) {
    assert.deepEqual(shareLocation({ ...sample, lat }, area), locality);
  }
});
test('preserva ceros y acepta coordenadas sin localidad solo con permiso explícito', () => {
  const t = { state: 'Jujuy', lat: -0.0001, lng: 0 };
  assert.deepEqual(shareLocation(t, area), { country: 'AR', state: 'Jujuy', lat: 0, lng: 0 });
  assert.equal(shareLocation(t, consent), null);
});
test('no inventa ubicación ni admite país incompatible o localidad fuera de esquema', () => {
  for (const fields of [{ state: 'X' }, { country: 'CL' }, { city: 'x'.repeat(51) }]) {
    assert.equal(shareLocation({ ...sample, ...fields }, consent), null);
  }
});
