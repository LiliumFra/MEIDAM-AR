export const emptyMirror = () => ({ cursor: null, cases: new Map() });

function originKey(origin) {
  if (typeof origin?.publisher !== 'string' || !origin.publisher
    || typeof origin?.id !== 'string' || !origin.id) throw new Error('Origen incompleto');
  return JSON.stringify([origin.publisher, origin.id]);
}

export function applyPage(current, requestedCursor, page) {
  if (requestedCursor !== current.cursor) throw new Error('Respuesta para un cursor anterior');
  if (!Array.isArray(page?.changes)) throw new Error('Página inválida');
  if (page.changes.length === 0) return current;

  const next = page.next_cursor;
  if (typeof next !== 'string' || !next || next === current.cursor) {
    throw new Error('El cursor no avanza');
  }
  const cases = new Map(current.cases);
  for (const change of page.changes) {
    const key = originKey(change.origin);
    if (change.event === 'delete') {
      cases.delete(key);
    } else if (change.event === 'upsert') {
      const doc = change.document;
      const candidates = [doc?.lost_pet, doc?.found_pet, doc?.seen_pet].filter(Boolean);
      if (candidates.length !== 1 || originKey(candidates[0].origin) !== key) {
        throw new Error('No coincide el origen del documento');
      }
      cases.set(key, structuredClone(doc));
    } else {
      throw new Error('Tipo de cambio desconocido');
    }
  }

  return { cursor: next, cases };
}
