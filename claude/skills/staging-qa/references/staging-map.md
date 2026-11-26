# Staging map per repo

Merging to `master` deploys to staging. A bot opens `master -> deployed` (the train) within ~60 s. Only the train
promotes to production, and every train auto-merges in 3 to 15 min. To check staging first, hold it with `deploy-hold`: skill `ship-pr`, "Check staging before production". Staging occupancy rules: skill `ship-pr`.

| Repo | App | Staging host(s) | Deploy | Workflow name on master |
|---|---|---|---|---|
| sales-platform | signup-web | `dev-signup-web.lawnstarter.com`, `dev-signup-web.lawnlove.com`, `dev-signup-web.homegnome.com` | Cloudflare Pages, `ci.yml` | `Build and Deploy` (matrix: app x brand, 6 jobs) |
| sales-platform | sales-tool | `dev-sales-tool.lawnstarter.com`, `.lawnlove.com`, `.homegnome.com` | Cloudflare Pages | same run |
| customer-platforms | customer-web (My) | `dev-my.lawnstarter.com` | Cloudflare Pages, `deploy-customer-web.yml` / `call__deploy-web-flow.yml` | check `gh run list --branch master` |
| admin.lawnstarter.com | admin | `dev-admin.lawnstarter.com` | Cloudflare Pages, `deploy.yml` | `Deploy to Cloudflare Pages` |
| api.lawnstarter.com | api | `dev-api.lawnstarter.com` (GraphQL at `/graphql`) | EKS via `build-master.yml` | check `gh run list --branch master` |
| signup-api | signup-api | `dev-signup-api.lawnstarter.com/graphql` | EKS via `build.yml` | check `gh run list --branch master` |
| properties-api | properties | `dev-properties-api.lawnstarter.com` | EKS | check |

Traps:
- `dev-signup.lawnstarter.com` is S3/CloudFront, NOT signup-web staging. Use `dev-signup-web.<brand>.com`.
- Cloudflare Pages custom domains point at the latest master deploy. Old chunk hashes disappear from the custom
  domain but stay reachable on the deployment-specific `<hash>.<project>.pages.dev` URL.
- PR preview URLs live in the PR comment "Deploying with Cloudflare Pages" (`pe-XXXXX.<project>.pages.dev`).
  Preview is the PR branch build, not staging.
- Browser HTTP cache: a `cache-control: public, max-age=14400` response from the OLD build can survive the deploy.
  Use a fresh URL variant or clear the cache (firefox-tricks.md) before "after" screenshots.
- Signup-web cart: create one by walking Mowing -> contact-info (address autocomplete: set input value, wait 2.5 s,
  click the suggestion by `elementFromPoint` below the input) -> Continue. URL becomes `/cart/<hashId>/scheduling`.
- Logins for Sales Tool / Admin staging: `~/.claude/CLAUDE.md`. Devbox (`pe-XXXXX` namespaces) is a different flow:
  personal `devbox-admin-login` skill in `brain/.claude/skills/`.

Deploy status commands:

```bash
gh run list --repo lawnstarter/<repo> --branch master --limit 15 \
  --json databaseId,workflowName,status,conclusion,headSha --jq '.[] | "\(.databaseId) \(.status) \(.conclusion) \(.headSha[0:8]) \(.workflowName)"'
gh run view <id> --repo lawnstarter/<repo> --json jobs --jq '.jobs[] | "\(.status) \(.conclusion) \(.name[0:80])"'
gh pr list --repo lawnstarter/<repo> --state open --base deployed --json number,title,mergeStateStatus
```

api.lawnstarter.com since 2026-11-09: staging is owned by the cloudops-agent Staging queue (board in `#api-staging`, CloudOps Bot `Now: … · Line: …`). Staging queue labels: `staging-check` (merged PR, 60 min), `staging-hold` (open PR, 2 h). They do not hold the train.
