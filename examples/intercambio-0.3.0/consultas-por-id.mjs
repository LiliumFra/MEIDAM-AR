const MAX_IDS = 50;
const MAX_ID_LENGTH = 255;

export function consultasPorId(ids) {
  if (!Array.isArray(ids)) throw new TypeError('Se esperaba una lista de origin.id');
  const unique = new Set();
  for (const id of ids) {
    if (typeof id !== 'string' || id === '' || id.includes(',') ||
        /[\uD800-\uDFFF]/u.test(id) || [...id].length > MAX_ID_LENGTH) {
      throw new TypeError('origin.id no válido para la consulta');
    }
    unique.add(id);
  }
  const keys = [...unique];
  const queries = [];
  for (let i = 0; i < keys.length; i += MAX_IDS) {
    const query = new URLSearchParams({ids: keys.slice(i, i + MAX_IDS).join(',')});
    queries.push(`/meidam/v1/cases?${query}`);
  }
  return queries;
}
