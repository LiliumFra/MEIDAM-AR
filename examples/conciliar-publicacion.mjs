export function reconcilePublication(expected, response) {
  if (!response) return 'consultar_estado';
  const { method, status, body } = response;
  if (method !== 'POST' && method !== 'GET') return 'respuesta_no_verificable';
  if (status === 429) return 'esperar_retry_after';
  if (method === 'GET' && status === 404) return 'no_encontrado_revisar';
  if (status !== (method === 'POST' ? 202 : 200)
    || !expected?.publisher || !expected?.id
    || body?.origin?.publisher !== expected.publisher || body?.origin?.id !== expected.id) {
    return 'respuesta_no_verificable';
  }
  if (method === 'POST') return body.status === 'received' ? 'consultar_estado' : 'respuesta_no_verificable';
  switch (body.status) {
    case 'received': case 'held': return 'aun_no_publicado';
    case 'withdrawn': return 'retirado';
    case 'rejected': case 'failed': return 'no_publicado_revisar';
    case 'published': {
      if (typeof body.url !== 'string') return 'respuesta_no_verificable';
      try {
        const url = new URL(body.url);
        if (url.protocol === 'https:' && url.hostname && !url.username && !url.password) return 'publicado';
      } catch { return 'respuesta_no_verificable'; }
      return 'respuesta_no_verificable';
    }
    default: return 'respuesta_no_verificable';
  }
}
