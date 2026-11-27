---
name: run-tests
description: Rule for tests on this machine - no local tests, quality gates, Docker or backyard (CI is the gate); capped per repo commands only when Leonardo asks for a local run. Use before running any test, test suite, quality gate, jest, yarn test, artisan test, pest or phpunit command.
---

# Run tests safely

**Rule (Leonardo 2026-11-27, workers ate all the RAM): no local tests, quality gates, Docker or backyard.** CI on the PR is the gate. Verify on the PR preview against staging or on the PR devbox. ls-eng asks for local signoff: skip it, say why in the PR body.

## Only when Leonardo asks for a local run

Default jest uses 19 workers and eats all 30 GB RAM. Never run bare `jest`, `yarn test` or `artisan test`.

- **Never run tests (jest or PHP) uncapped on my machine.** Default jest = 19 workers, eats all 30GB RAM. Only run tests with caps + hard RAM limit, never bare `jest`/`yarn test`/`artisan test`:
  - Jest: `systemd-run --user --scope -p MemoryMax=8G -p MemorySwapMax=0 env NODE_OPTIONS=--max-old-space-size=2048 node_modules/.bin/jest --maxWorkers=2 --workerIdleMemoryLimit=1G <path>`
  - PHP (api.lawnstarter.com, PHPUnit not Pest): host PHP 8.5 lacks mbstring/pdo_sqlite, so run in docker: `docker run --rm --memory=8g --memory-swap=8g --user 1000:1000 -e HOME=/tmp -v $PWD:/var/www/app -w /var/www/app lawnstarter/api-base-8.5-cli:local php -d memory_limit=1G artisan test --parallel --processes=4 --no-coverage <path>`. Watch with `docker stats`.
  - PHP (signup-api, Pest): `docker run --rm --memory=8g --memory-swap=8g --user 1000:1000 -e HOME=/tmp -v /dev/null:/usr/local/etc/php/conf.d/98-ddtrace.ini:ro --entrypoint sh -v $PWD:/var/www/app -w /var/www/app lawnstarter/signup-api-cli:latest -c './vendor/bin/pest <path>'`. The ddtrace mount is required: without it ~76 Log::spy tests fail (verified 2026-11-09). Docker bridge DNS hangs on this host; composer/network in a container needs `--network host`. vendor/ is not committed: copy from a sibling worktree with the same composer.lock instead of composer install.
  - Shell shortcuts `jsafe` / `phpsafe` exist in `~/.bashrc` (interactive shell only; agent Bash use full commands above).
  - Global guard: `~/.config/jest-guard/preload.cjs` loaded via `NODE_OPTIONS=--require=...` (`~/.bashrc` + `~/.config/environment.d/60-jest-guard.conf`). Any jest run without `--maxWorkers`/`-w` gets `--maxWorkers=2 --workerIdleMemoryLimit=1G`. Override: `JEST_GUARD_WORKERS=4`, disable: `JEST_GUARD_OFF=1` (never set it). Guard caps workers only; still use the systemd-run RAM cap.
  - Docker global cap: `/etc/docker/daemon.json` `cgroup-parent: docker-limited.slice` (12G, no swap, shared by ALL containers incl. mysql/redis). Covers compose `exec`, signup-api Pest, api PHPUnit. Check: `systemctl show docker-limited.slice -p MemoryCurrent`. Docker Desktop context ignores it.
  - api quality gate: `bash <ls-eng plugin root>/scripts/quality/run_gate.sh -- composer run-script --timeout=0 quality` from the repo root (what `/ls-eng:commit` runs). `LS_QUALITY_WORKERS=2` and `LS_QUALITY_LAUNCHER` in `~/.claude/settings.json` `env` make it safe: launcher `home/claude/bin/quality-launcher.sh` takes the flock (`home/work/quality-gate.lock`, one at a time: two hit the 12G cap) and runs it in docker with `--memory=11g`, the main `.git` mounted (a bare `docker run -v $PWD` fails in a worktree: "not a git repository") and the host user. Never run `composer quality` on the host or with other limits: 8g or 4 workers gets phpstan OOM-killed (exit 137, PE-90717). Verified 2026-11-26: full gate passed in 12 min. JS gates: launcher leaves them unchanged, keep `flock home/work/quality-gate-js.lock`.
  - Jest cleanup: kill only your own processes, never by name (`pkill jest`, `killall node`): other workers' gates run at the same time. From your worktree root: `for p in $(pgrep -f jest); do case $(readlink /proc/$p/cwd) in "$PWD"*) kill $p;; esac; done`. Seen: PE-90699 gate failed, "jest worker terminated by another process" (2026-11-26).
  - Prefer single file or folder over full suite. Run in background, watch scope RAM (`systemctl --user show <unit>.scope -p MemoryCurrent`), stop if over 7.5GB.
  - Verified 2026-10-16: customer-modules full suite (466 suites) peaked 2.4GB; api Unit suite (8887 tests) peaked 2GB in docker.
