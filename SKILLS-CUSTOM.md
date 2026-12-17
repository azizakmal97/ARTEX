# Custom skills in this fork (azizakmal97/ARTEX)

This fork = `BaaRai/ARTEX` main + **43 reviewed skills** copied from `anonartex/Artex`
(its 58 skills minus 5 excluded, 10 shared ones left as BaaRai's own, 4 scrubbed of real
company/handle/ID strings, wordlist paths noted). Source review: 2026-12-17.

- 39 included as-is + 4 fixed (`bug-bounty-automation`, `hackerone-api`, `hackenproof-api`, `intigriti-api`).
- Excluded: `caldera-adversary-emulation`, `continue-extension`, `credking-operations`, `local-llm-routing`, `youmaypasser-operations`.

## Sync with BaaRai latest (skills stay)
```bash
bash scripts/sync-baarai.sh
```
It fetches `upstream` (BaaRai/ARTEX), rebases this fork's skills commit onto `upstream/main`,
pushes to `origin` (this fork), refreshes the Docker stack, and copies `skills/` into the
`/app/skills` volume (`docker compose ... cp ./skills/. artex:/app/skills`).

On this machine the local stack uses `docker-compose.local.yml` (untracked, gitignored):
```bash
docker compose -f docker-compose.ghcr.yml -f docker-compose.desktop.yml -f docker-compose.local.yml up -d
docker compose -f docker-compose.ghcr.yml -f docker-compose.desktop.yml -f docker-compose.local.yml cp ./skills/. artex:/app/skills
```
