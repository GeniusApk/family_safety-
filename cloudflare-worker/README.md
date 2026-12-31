# Cloudflare TURN Worker

Mints short-lived Cloudflare TURN credentials for live check-in sessions.
The TURN key stays server-side; apps only receive expiring credentials.

```bash
npm install
npx wrangler secret put TURN_KEY_ID
npx wrangler secret put TURN_KEY_API_TOKEN
npx wrangler secret put TEST_TOKEN
npm run deploy
```

Full guide: `../docs/CLOUDFLARE_TURN.md`
