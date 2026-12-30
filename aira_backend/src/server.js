import http from 'node:http';

const PORT = Number(process.env.PORT || 8787);
const API_KEY = process.env.OPENAI_API_KEY;
const MODEL = process.env.OPENAI_MODEL;
const GATEWAY_TOKEN = process.env.AIRA_GATEWAY_TOKEN;
const allowedOrigins = (process.env.ALLOWED_ORIGINS || '').split(',').map(v => v.trim()).filter(Boolean);
const buckets = new Map();
const WINDOW_MS = 60_000;
const MAX_REQUESTS = 20;
const MAX_BODY = 64 * 1024;

function send(res, status, payload) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(JSON.stringify(payload));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', chunk => {
      raw += chunk;
      if (Buffer.byteLength(raw) > MAX_BODY) {
        reject(new Error('BODY_TOO_LARGE'));
        req.destroy();
      }
    });
    req.on('end', () => {
      try { resolve(JSON.parse(raw || '{}')); }
      catch { reject(new Error('INVALID_JSON')); }
    });
    req.on('error', reject);
  });
}

function rateLimited(key) {
  const now = Date.now();
  const current = buckets.get(key);
  if (!current || now - current.startedAt >= WINDOW_MS) {
    buckets.set(key, { startedAt: now, count: 1 });
    return false;
  }
  current.count += 1;
  return current.count > MAX_REQUESTS;
}

function extractText(data) {
  if (typeof data.output_text === 'string') return data.output_text.trim();
  const parts = [];
  for (const item of data.output || []) {
    for (const content of item.content || []) {
      if (content.type === 'output_text' && typeof content.text === 'string') parts.push(content.text);
    }
  }
  return parts.join('\n').trim();
}

const server = http.createServer(async (req, res) => {
  const origin = req.headers.origin;
  if (origin && allowedOrigins.length && !allowedOrigins.includes(origin)) {
    return send(res, 403, { error: 'Origin not allowed.' });
  }
  if (origin && allowedOrigins.includes(origin)) {
    res.setHeader('Access-Control-Allow-Origin', origin);
    res.setHeader('Vary', 'Origin');
  }
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  res.setHeader('Access-Control-Allow-Methods', 'POST, GET, OPTIONS');
  if (req.method === 'OPTIONS') { res.writeHead(204); return res.end(); }
  if (req.method === 'GET' && req.url === '/health') return send(res, 200, { ok: true, service: 'aira-gateway' });
  if (req.method !== 'POST' || req.url !== '/chat') return send(res, 404, { error: 'Not found.' });

  if (!API_KEY || !MODEL) return send(res, 503, { error: 'AI gateway is not configured.' });
  if (GATEWAY_TOKEN && req.headers.authorization !== `Bearer ${GATEWAY_TOKEN}`) {
    return send(res, 401, { error: 'Unauthorized.' });
  }
  const ip = (req.headers['x-forwarded-for'] || req.socket.remoteAddress || 'unknown').toString().split(',')[0].trim();
  if (rateLimited(ip)) return send(res, 429, { error: 'Too many requests. Please wait a minute.' });

  try {
    const body = await readBody(req);
    if (!Array.isArray(body.messages) || body.messages.length === 0 || body.messages.length > 30) {
      return send(res, 400, { error: 'messages must contain between 1 and 30 items.' });
    }
    const messages = body.messages.map(item => {
      if (!item || !['user', 'assistant'].includes(item.role) || typeof item.content !== 'string') {
        throw new Error('INVALID_MESSAGES');
      }
      return { role: item.role, content: item.content.slice(0, 8000) };
    });

    const upstream = await fetch('https://api.openai.com/v1/responses', {
      method: 'POST',
      headers: { 'Authorization': `Bearer ${API_KEY}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: MODEL,
        instructions: 'You are Aira, a helpful personal AI assistant. Reply naturally and concisely. Match the user language, including Hindi or Hinglish. Never claim to have performed a device action unless a trusted device tool confirms it.',
        input: messages
      }),
      signal: AbortSignal.timeout(45_000)
    });
    const data = await upstream.json().catch(() => ({}));
    if (!upstream.ok) {
      console.error('OpenAI gateway error:', upstream.status, data?.error?.type || 'unknown');
      return send(res, 502, { error: 'AI service could not complete the request.' });
    }
    const reply = extractText(data);
    if (!reply) return send(res, 502, { error: 'AI service returned no text.' });
    return send(res, 200, { reply });
  } catch (error) {
    if (error.message === 'BODY_TOO_LARGE') return send(res, 413, { error: 'Request is too large.' });
    if (error.message === 'INVALID_JSON' || error.message === 'INVALID_MESSAGES') return send(res, 400, { error: 'Invalid request body.' });
    console.error('Aira gateway request failed:', error.name || 'Error');
    return send(res, 500, { error: 'Something went wrong. Please try again.' });
  }
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`Aira gateway listening on port ${PORT}`);
});
