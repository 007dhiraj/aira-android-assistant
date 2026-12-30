# Aira AI gateway

A small Node.js 20+ server that keeps the OpenAI API key off the mobile app and exposes `POST /chat`.

## Run
1. Copy `.env.example` to `.env`.
2. Set `OPENAI_API_KEY` and `OPENAI_MODEL` in your local environment or hosting provider secrets.
3. Run `npm start`.

The server exposes `GET /health` and `POST /chat`. Chat requests use the Responses API and accept `{ "messages": [{ "role": "user", "content": "..." }] }`; success returns `{ "reply": "..." }`.

## Production requirements
- Deploy behind HTTPS.
- Set a strong `AIRA_GATEWAY_TOKEN` or, preferably, replace the simple optional token gate with Firebase Authentication/App Check verification before public release.
- Set exact `ALLOWED_ORIGINS` for web clients.
- Use hosting-level rate limits/WAF and monitor usage; the included per-process IP limit is only a basic fallback and resets on restart.
- Configure secrets in the host dashboard, never commit real keys or tokens.
- Review privacy/retention disclosures before collecting voice transcripts.

This is a starter gateway, not a deployed service. No API key or paid API usage is included.
