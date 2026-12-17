---
name: hackenproof-api
description: Invoke this skill when calling the HackenProof bug bounty platform REST API — JWT Bearer auth, the Cloudflare Managed Challenge blocking all endpoints from plain HTTP clients (needs an authenticated browser session), and known endpoints. General API reference; see this repo's CLAUDE.md Engagement History for the current mission.
trigger: hackenproof api, hackenproof token, hackenproof credential, hackenproof programs, hackenproof submissions, hackenproof.com api, hackenproof researcher
---

# HackenProof API

**Mission status:** general API reference — the Cloudflare-blocking finding below reads as
empirically tested (DNS failure on `api.hackenproof.com`, CF challenge confirmed on the real
domain) rather than guessed, so it stays valid regardless of the current engagement.

**Environment note:** **the Cloudflare-bypass workflow below assumes "Playwright MCP" with an
externally-launched Chrome on `--remote-debugging-port=9222`**. ARTEX's own browser automation is
the baked-in `playwright-cli` command (open/goto/eval/snapshot), which should work for the same
purpose (navigate to establish a Cloudflare `cf_clearance` cookie, then `playwright-cli eval` to
fire the authenticated `fetch()` call) but has not been tried against HackenProof's Cloudflare
challenge from inside this container — treat the exact commands below as needing a fresh pass with
`playwright-cli`'s real syntax, not copy-paste ready.

## Auth

Credentials come from environment variables:

```bash
export HP_JWT='<HACKENPROOF_JWT>'
```

Send it as a Bearer token:

```bash
curl -s "https://hackenproof.com/api/v1/me" \
  -H "Authorization: Bearer $HP_JWT" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json"
```

**Auth format:** Bearer JWT token (NOT Basic Auth, NOT PAT)

### JWT Details

The JWT carries the usual claims — `sub` (account user ID), `scp` (scope), `exp` / `iat`
(timestamps) and `jti` (token ID):

```json
{
  "sub": "<user_id>",
  "scp": "user",
  "exp": 0,
  "iat": 0,
  "jti": "<token_id>"
}
```

Rotate the token whenever it expires; decode it with `jq` on the payload segment to read `exp`.

---

## CRITICAL: Cloudflare Bot Protection

**HackenProof's entire API is behind Cloudflare Managed Challenge.** Standard HTTP clients (curl, PowerShell `Invoke-RestMethod`, WSL curl) are blocked — even with browser User-Agent headers.

- `api.hackenproof.com` — does not exist (DNS failure)
- `hackenproof.com/api/v1/*` — Cloudflare challenge on all endpoints

### Working approach: Playwright with active browser session

API calls must be made from a browser that has already solved the Cloudflare challenge and holds a valid `cf_clearance` cookie. Use Playwright MCP:

```
# Requires Chrome launched with --remote-debugging-port=9222
# and an active logged-in session at hackenproof.com
```

```javascript
// Via Playwright MCP — navigate first to establish CF session, then hit API
// browser_navigate: https://hackenproof.com
// browser_evaluate: fetch('/api/v1/programs', { headers: { Authorization: 'Bearer <TOKEN>' } })
```

### Alternative: extract cf_clearance from browser

1. Open hackenproof.com in Chrome, solve any CF challenge
2. Copy `cf_clearance` cookie value from DevTools → Application → Cookies
3. Include in requests:

```bash
curl -s "https://hackenproof.com/api/v1/programs" \
  -H "Authorization: Bearer <JWT>" \
  -H "Cookie: cf_clearance=<VALUE>" \
  -H "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36"
```

---

## Base URL

```
https://hackenproof.com/api/v1/
```

Note: `api.hackenproof.com` does NOT exist — the API lives on the main domain.

---

## Known Endpoints (from Cloudflare challenge responses)

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/api/v1/programs` | GET | List programs (CF-protected) |
| `/api/v1/me` | GET | Current user profile |
| `/api/v1/researcher/profile` | GET | Researcher profile |

All return Cloudflare challenge or 403 without a valid browser session.
