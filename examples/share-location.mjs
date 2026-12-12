// Ejemplo no normativo de preparación de ubicación antes de compartir
// un caso encontrado. La plataforma debe verificar el consentimiento por
// separado. Tres decimales reducen detalle, pero no garantizan anonimato.
import { readFileSync } from 'node:fs';

const schema = JSON.parse(readFileSync(new URL(
  '../dist/standard/0.3.0/pet.schema.json', import.meta.url,
), 'utf8'));
const states = new Set(schema.$defs.location.properties.state.oneOf.map(option => option.const));
const validCoordinate = (n, bound) =>
  typeof n === 'number' && Number.isFinite(n) && Math.abs(n) <= bound;
const roundCoordinate = (n) => Number(n.toFixed(3)) || 0;

export function shareLocation(input, options) {
  if (options?.consent !== true || !input || typeof input !== 'object' || Array.isArray(input)) {
    return null;
  }
  if (!states.has(input.state) || (input.country != null && input.country !== 'AR')) return null;
  const shared = { country: 'AR', state: input.state };
  const city = typeof input.city === 'string' ? input.city.trim() : '';
  if (city && Array.from(city).length <= 50) shared.city = city;
  if (options.approximateArea === true
    && validCoordinate(input.lat, 90) && validCoordinate(input.lng, 180)) {
    shared.lat = roundCoordinate(input.lat);
    shared.lng = roundCoordinate(input.lng);
  }
  return shared.city || Object.hasOwn(shared, 'lat') ? shared : null;
}
