---
name: hackerone-api
description: Invoke this skill when calling the HackerOne REST API v1 — Hacker API (reports, programs, bounties, earnings) and Customer/Program API endpoints, auth format, pagination, rate limits, and error codes. Kept as general API reference; see this repo's CLAUDE.md Engagement History for the current mission.
trigger: hackerone api, h1 api, hackerone reports api, hackerone token, hackerone credential, hackerone endpoint, api.hackerone.com, hackerone bounty api, hackerone program api, hackerone hacker api
---

# HackerOne API

**Mission status:** the API facts below are general HackerOne REST API reference (verified against
HackerOne's own docs where checkable) and stay valid regardless of the current engagement.

## Auth

Credentials come from environment variables — no vault tooling is assumed:

```bash
export H1_USERNAME='<handle>'
export H1_API_TOKEN='<token>'
```

curl accepts `-u` directly from the variables:

```bash
# Test auth — use /programs, NOT /me (see endpoint notes below):
curl -s -u "$H1_USERNAME:$H1_API_TOKEN" \
  "https://api.hackerone.com/v1/hackers/programs" | jq .
```

### Auth Format — Username is your HackerOne handle

HackerOne Basic Auth format: `<handle>:<api_token>`

- The **username is your HackerOne handle** — confirmed via live testing
- The docs mention "API Token Identifier" but the modal only shows the token value; the handle is correct
- Tokens contain special characters (`+`, `/`, `=`) — pass them through env vars or a quoted shell variable, never retype them into an interactive prompt

### Regenerating the token

1. Go to hackerone.com/settings/api_token
2. Click "click here" to revoke → "Generate API token"
3. Copy the token from the modal (shown once only) — no separate identifier field exists
4. Export it as `H1_API_TOKEN` in the shell that runs the calls

---

## Base URL & Versioning

```
https://api.hackerone.com/v1/
```

- HTTPS only; all responses are JSON
- Version in URL path (`/v1/`)
- JSON API specification compliant

---

## Hacker API Endpoints

Base path: `/v1/hackers/`

| Endpoint | Method | Description | Notes |
|----------|--------|-------------|-------|
| `/v1/hackers/programs` | GET | List programs (public + enrolled) | **Use this to test auth — confirmed working** |
| `/v1/hackers/reports` | GET | List submitted reports | Returns 401 if account has zero reports — not an auth failure |
| `/v1/hackers/reports/{id}` | GET | Get a specific report | |
| `/v1/hackers/payments` | GET | Bounty/payment history | |

> **NOTE:** `/v1/hackers/me` does NOT exist — returns 401 misleadingly. Always use `/v1/hackers/programs` to verify auth.

> **NOTE:** `/v1/hackers/reports` returns 401 (not 404) when the account has zero submitted reports — expected behavior.

```bash
# Verify auth
curl -s -u "$H1_USERNAME:$H1_API_TOKEN" \
  "https://api.hackerone.com/v1/hackers/programs" | jq .

# List reports (only works if reports exist)
curl -s -u "$H1_USERNAME:$H1_API_TOKEN" \
  "https://api.hackerone.com/v1/hackers/reports?page[size]=25" | jq .
```

---

## Customer/Program API Endpoints (requires program membership)

| Resource | Key Endpoints |
|----------|--------------|
| Reports | `GET/POST /reports`, `GET /reports/{id}` |
| Activities | `GET /activities/{id}`, `GET /incremental/activities` |
| Programs | `GET /programs`, `GET /programs/{id}` |
| Users | `GET /users/{id}` |
| Analytics | `GET /analytics` |
| Assets | Full CRUD + tagging, ports, scope |
| Automations | Create/manage automated workflows |
| Credentials | Full CRUD + assign/revoke |
| Email | `POST /email` — send markdown emails |
| HAI (Preview) | `POST /hai/chat/completions` — AI completions with program context |

---

## Pagination

```bash
resp=$(curl -s -u "$H1_USERNAME:$H1_API_TOKEN" \
  "https://api.hackerone.com/v1/hackers/programs?page[size]=100")
# .data        array of objects
# .links.next  next page URL (null if last page)
# .meta        metadata (max_updated_at etc.)
echo "$resp" | jq '.data, .links.next, .meta'
```

Default page size: 25 | Maximum: 100

---

## Rate Limits

| Operation | Limit |
|-----------|-------|
| Read (GET) | 600 req/min |
| Write (POST/PUT/PATCH) | 25 req/20 sec |
| Structured scopes | 50 req/min |

429 response when exceeded.

---

## Error Codes

| Code | Meaning |
|------|---------|
| 400 | Bad Request — malformed payload |
| 401 | Unauthorized — wrong handle/token, OR no submitted reports on /reports endpoint |
| 403 | Forbidden — insufficient permissions |
| 404 | Not Found |
| 406 | Not Acceptable |
| 422 | Unprocessable Entity — validation failure |
| 429 | Rate limit exceeded |
| 500 | Server error |
| 503 | Service unavailable |

---

## curl Examples

Runs directly in ARTEX's container shell — curl is installed, no WSL layer needed (there isn't
one). `H1_USERNAME` / `H1_API_TOKEN` come from the environment (see Auth above).

```bash
# Test auth — programs endpoint (confirmed working)
curl -s -u "$H1_USERNAME:$H1_API_TOKEN" "https://api.hackerone.com/v1/hackers/programs?page[size]=1" | jq .

# List reports (requires submitted reports to exist)
curl -s -u "$H1_USERNAME:$H1_API_TOKEN" "https://api.hackerone.com/v1/hackers/reports?page[size]=10" | jq .

# Get specific report by ID
curl -s -u "$H1_USERNAME:$H1_API_TOKEN" https://api.hackerone.com/v1/hackers/reports/<report_id> | jq .
```
