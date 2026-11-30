#!/bin/sh
# Branch and open-train watch precheck for Vigia. Exit 0 wakes the bot, exit 1 stays silent.
# Usage: watch-branch.sh <key> <owner/repo> <branch> [train base branch]
# Wakes when the head commit of <branch> changes (someone merged or pushed), and, with a train base
# (for example `deployed`), when the set of open PRs into that base changes (a release train opened, merged or closed).
# The first run only records the state. State: ~/.orca/bots/vigia/bin/<key>.branch
[ $# -ge 3 ] || { echo "usage: $0 <key> <owner/repo> <branch> [train-base]" >&2; exit 1; }
K=$1; R=$2; B=$3; T=${4:-}
D="$HOME/.orca/bots/vigia/bin"; P="$D/$K"; mkdir -p "$D"
h=$(gh api "repos/$R/commits/$B" --jq .sha 2>/dev/null) || exit 1
[ -n "$h" ] || exit 1
t=-
[ -n "$T" ] && { t=$(gh pr list -R "$R" --base "$T" --state open --json number --jq '[.[].number]|sort|map(tostring)|join(",")' 2>/dev/null) || exit 1; }
sig="$h/${t:-none}"
[ -f "$P.branch" ] || { echo "$sig" > "$P.branch"; exit 1; }
[ "$sig" = "$(cat "$P.branch")" ] && exit 1
echo "$sig" > "$P.branch"
exit 0
