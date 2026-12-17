---
name: intigriti-api
description: Invoke this skill when calling the Intigriti bug bounty platform REST API — Bearer PAT auth, researcher endpoints (programs, submissions), pagination, and the separate Intigriti PWN CTF platform's BFF/OIDC architecture. General API reference; see this repo's CLAUDE.md Engagement History for the current mission.
trigger: intigriti api, intigriti token, intigriti pat, intigriti credential, intigriti programs, intigriti submissions, api.intigriti.com, intigriti researcher api, intigriti pwn, pwn.intigriti.rocks, intigriti ctf, challengeoclock, flagproject
---

# Intigriti API

**Mission status:** general API reference — the API facts below check out against Intigriti's own
API docs/Swagger (base URL, Bearer-PAT auth confirmed) and stay valid regardless of the current
engagement.

**Environment note:** the PWN CTF section's Playwright instructions assume an external Chrome
debug session plus `page.request`/`page.evaluate` Playwright-test-library calls. ARTEX's own
browser automation is the baked-in `playwright-cli` command, whose `eval`/`find`/`snapshot`
subcommands are the real equivalent here, not the `page.evaluate(...)` snippets below. The PWN
section also needs a WireGuard client/config set up inside this container if that CTF work
resumes from here — no config path is shipped with this skill.

## Auth

Credentials come from environment variables:

```bash
export INTIGRITI_PAT='<YOUR_PAT>'
```

Test auth — `/programs` confirmed working:

```bash
curl -s -H "Authorization: Bearer $INTIGRITI_PAT" \
  "https://api.intigriti.com/external/researcher/v1/programs?limit=1" | jq .
```

**Auth format:** Bearer token (PAT), NOT Basic Auth. Unlike HackerOne.

### PAT Rotation (6-month cycle)

- PATs expire on a 6-month cycle — note the generation date when you create one.
- **Generate / rotate a PAT at:** https://app.intigriti.com/profile/apikeys

---

## Base URL

```
https://api.intigriti.com/external/researcher/v1/
```

- HTTPS only; all responses are JSON

---

## Researcher API Endpoints

| Endpoint | Method | Description | Notes |
|----------|--------|-------------|-------|
| `/programs` | GET | List all programs (206+ returned) | **Use to test auth — confirmed working** |
| `/programs/{id}` | GET | Get specific program details | |
| `/submissions` | GET | List your submissions | |
| `/submissions/{id}` | GET | Get specific submission | |

> **NOTE:** `/me` does NOT exist — returns 404. Use `/programs` to verify auth.

```bash
# Verify auth + list programs
curl -s -H "Authorization: Bearer $INTIGRITI_PAT" \
  "https://api.intigriti.com/external/researcher/v1/programs" | jq .

# Paginate
curl -s -H "Authorization: Bearer $INTIGRITI_PAT" \
  "https://api.intigriti.com/external/researcher/v1/programs?limit=25&offset=0" | jq .
```

---

## Program Object Fields

```json
{
  "id": "uuid",
  "handle": "program-handle",
  "name": "Program Name",
  "following": false,
  "minBounty": { "value": 0.0, "currency": "EUR" },
  "maxBounty": { "value": 5000.0, "currency": "EUR" },
  "confidentialityLevel": { "id": 4, "value": "Public" },
  "status": { "id": 3, "value": "Open" },
  "type": { "id": 1, "value": "Bug Bounty" },
  "webLinks": { "detail": "https://app.intigriti.com/..." },
  "industry": "Software"
}
```

---

## curl Examples

```bash
# PAT comes from INTIGRITI_PAT (see Auth above)

# Test auth
curl -s -H "Authorization: Bearer $INTIGRITI_PAT" \
  "https://api.intigriti.com/external/researcher/v1/programs?limit=1" | jq .

# List programs
curl -s -H "Authorization: Bearer $INTIGRITI_PAT" \
  "https://api.intigriti.com/external/researcher/v1/programs" | jq '.records | length'
```

---

## Intigriti PWN CTF Platform (app.pwn.intigriti.rocks)

**Separate** platform from the production API above. Different auth, different architecture.

### Architecture

- **Frontend:** Angular SPA, routes under `/researcher/...`
- **BFF:** Duende BFF proxies all `/api/` paths; client `bff-init` REQUIRES PAR
- **OIDC server:** `https://login.pwn.intigriti.rocks` (Duende Identity Server)
- **External API:** `https://app.pwn.intigriti.rocks/api/external/researcher/v1/` — HTTP/3 QUIC (aborts in Playwright `page.request`; use `page.evaluate(fetch())` or PowerShell)
- **VPN:** WireGuard required; supply your own client and config file

### Auth Notes

- A production Intigriti PAT **does NOT work** on the CTF external API (separate system)
- BFF session cookie authenticates to core API (`/api/core/`) but NOT external API (`/api/external/researcher/v1/`) — UNAUTH001
- CTF PATs created via `POST /api/external/researcher/tokens` also return UNAUTH001 — BFF session likely lacks `researcher_external_api` scope
- `bff-init` requires PAR for all `/connect/authorize` calls; no public OIDC client found that works without PAR

### CSRF Fix (critical)

```javascript
// The CSRF cookie value is URL-encoded — MUST decode before use as header:
const raw = document.cookie.split(';').find(c => c.trim().startsWith('__Host-Intigriti.CsrfToken.Researcher='))
  ?.split('=').slice(1).join('=') || '';
const csrf = decodeURIComponent(raw);
// Then: headers['X-CSRF-TOKEN'] = csrf
```

### Bundle Fetch (must use browser evaluate)

```javascript
// WORKS (browser has session + handles QUIC):
const js = await page.evaluate(async () => (await fetch('/researcher/main-CWLUJAWC.js')).text());

// FAILS (page.request has no session for static files):
await page.request.get('/researcher/main-CWLUJAWC.js');  // returns HTML shell
```

### Supported OIDC Scopes (from bundle analysis)

Cypress test client (password grant) uses:
```
user_api core_api company_api groups_api feature_api support_api
configuration_api communication_api external_integrations_api
researcher_profile_api researcher_external_api_platform invoice_api baselinescanner_api
```
Note: `researcher_external_api_platform` ≠ `researcher_external_api` (both exist in OIDC discovery).

### Core API Submission Endpoints (all 403 for others' submissions)

Base: `/api/core/researcher/submissions/{handle}`
- `GET /` — full submission
- `GET /routing` — researcher vs company routing (Angular calls first)
- `GET /flyout-info` — sidebar program info
- `PUT /view` — mark as read
- `PUT /collaborators` — add collaborator
- `DELETE /collaborators/{userId}` — remove collaborator  
- `POST /message` — post message
- `POST /cve` — request CVE publication
- `POST /requestsupport` — request support

### CTF Program Info

| Field | Value |
|-------|-------|
| Company handle | `flagproject` |
| Program handle | `challengeoclock` |
| Program UUID | `<program_uuid>` |
| CTF account | `<handle>` / `<email>` |
| My userId | `<user_id>` |

**Full handoff doc:** `reports/intigriti-pwn-ctf-handoff.md`
