#!/usr/bin/env bash
# LS_QUALITY_LAUNCHER for this machine (ls-eng scripts/quality/run_gate.sh calls it with the gate command).
# Composer gate in api.lawnstarter.com: one at a time (flock), in docker with the RAM cap that passes.
# Any other gate runs unchanged. Settings and why: skill run-tests.
set -euo pipefail
[ "${1:-}" = "--" ] && shift
[ $# -gt 0 ] || { echo "usage: quality-launcher.sh <gate command...>" >&2; exit 2; }

lock=/home/leonardo/Projetos/Lawnstarter/home/work/quality-gate.lock
image=lawnstarter/api-base-8.5-cli:local

case "$(git remote get-url origin 2>/dev/null || true)" in
  *api.lawnstarter.com*) ;;
  *) exec "$@" ;;
esac
[ "$1" = composer ] || exec "$@"

# A parent that already holds the lock (old manual `flock ... <command>`) must not wait on itself.
locker=(flock "$lock")
pid=$$
while [ "$pid" -gt 1 ]; do
  if tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null | grep -q "^flock .*$lock"; then locker=(); break; fi
  pid="$(awk '{print $4}' "/proc/$pid/stat" 2>/dev/null || echo 1)"
done

args=(--rm --memory=11g --memory-swap=11g -e LS_QUALITY_WORKERS -e LS_QUALITY_PROCESSES)
# run_gate.sh puts a fake `nproc` first on PATH when LS_QUALITY_WORKERS is set: carry it into the container.
fake="$(command -v nproc || true)"
case "$fake" in */fake-nproc/nproc) args+=(-v "$fake:/usr/local/sbin/nproc:ro") ;; esac

# The gate needs git. In a worktree `.git` points at the main checkout, so mount that at the same path.
# Run as the host user so the report is not written as www-data.
args+=(--user "$(id -u):$(id -g)" -e HOME=/tmp -e COMPOSER_HOME=/tmp/composer
  -e GIT_CONFIG_COUNT=1 -e GIT_CONFIG_KEY_0=safe.directory -e "GIT_CONFIG_VALUE_0=*")
common="$(cd "$(git rev-parse --git-common-dir)" && pwd)"
case "$common" in "$PWD"/*) ;; *) args+=(-v "$common:$common") ;; esac

exec "${locker[@]}" docker run "${args[@]}" -v "$PWD:/var/www/app" -w /var/www/app "$image" "$@"
