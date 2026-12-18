#!/bin/sh
# PR watch precheck for Vigia, for repos the Orca GitHub app does not reach. Exit 0 wakes the bot, exit 1 stays silent.
# Usage: watch-pr.sh <owner/repo> <number>
# Wakes when the PR signature changes: state, mergeable, mergeStateStatus (BEHIND, DIRTY, CLEAN...),
# checks summary (running/red/green), review decision, review or comment count, head commit (new pushes), labels (for example deploy-hold).
# A draft PR gets /draft at the end, so leaving draft wakes the bot.
# The devbox label is left out: the devbox workflow adds and removes it many times, never a reason to act.
# Only the latest run of each check name counts (a cancelled run superseded by a rerun is not red).
# WATCH_PR_IGNORE='<regex>' leaves checks whose name matches out of the checks summary (a check known red on main, say).
# WATCH_PR_NOHEAD=1 leaves the head commit out (a release train moves with every merge to master).
# State: ~/.orca/bots/vigia/bin/pr-<owner>-<repo>-<n>.sig
[ $# -eq 2 ] || { echo "usage: $0 <owner/repo> <number>" >&2; exit 1; }
R=$1; N=$2
D="$HOME/.orca/bots/vigia/bin"; mkdir -p "$D"
P="$D/pr-$(echo "$R" | tr / -)-$N"
# WATCH_PR_STATE=1: wake only when the PR is merged, closed, reopened, or enters or leaves draft
# (a live worker owns its checks and pushes). State: pr-<owner>-<repo>-<n>.state
if [ "${WATCH_PR_STATE:-0}" = 1 ]; then
  sig=$(gh pr view "$N" -R "$R" --json state,isDraft --jq '.state+(if .isDraft then "/draft" else "/ready" end)' 2>/dev/null) || exit 1
  [ -n "$sig" ] || exit 1
  [ "$sig" = "$(cat "$P.state" 2>/dev/null)" ] && exit 1
  echo "$sig" > "$P.state"
  exit 0
fi
# WATCH_PR_DENY='<extended regex>': wake only when a new head commit leaves a PR diff that matches (a secret pushed, say).
# The regex runs on lines 'file:<path>' (each changed file) and '+<text>' (each added line),
# e.g. '^file:(.*/)?private-key\.pem$|^\+.*PRIVATE KEY'. State: pr-<owner>-<repo>-<n>.deny (last head checked)
if [ -n "${WATCH_PR_DENY:-}" ]; then
  h=$(gh pr view "$N" -R "$R" --json headRefOid --jq .headRefOid 2>/dev/null) || exit 1
  [ -n "$h" ] || exit 1
  [ "$h" = "$(cat "$P.deny" 2>/dev/null)" ] && exit 1
  d=$(gh pr diff "$N" -R "$R" 2>/dev/null) || exit 1
  f=$(gh pr diff "$N" -R "$R" --name-only 2>/dev/null) || exit 1
  echo "$h" > "$P.deny"
  { echo "$f" | sed 's/^/file:/'; echo "$d" | grep -E '^\+' | grep -vE '^\+\+\+ '; } | grep -qE "$WATCH_PR_DENY" && exit 0
  exit 1
fi
sig=$(gh pr view "$N" -R "$R" --json state,mergeable,mergeStateStatus,reviewDecision,reviews,comments,statusCheckRollup,headRefOid,labels,isDraft --jq '
  [.statusCheckRollup|group_by(.name//.context//"")|map(sort_by(.startedAt//.createdAt//"")|last)[]|select((env.WATCH_PR_IGNORE//"")=="" or (((.name//.context//"")|test(env.WATCH_PR_IGNORE))|not))|(.conclusion//.state//"")|ascii_upcase] as $c
  | (if ($c|length)==0 then "none"
     elif ($c|map(select(.=="FAILURE" or .=="ERROR" or .=="TIMED_OUT" or .=="CANCELLED" or .=="STARTUP_FAILURE"))|length)>0 then "red"
     elif ($c|map(select(.=="" or .=="PENDING" or .=="IN_PROGRESS" or .=="QUEUED" or .=="EXPECTED"))|length)>0 then "running"
     else "green" end) as $ci
  | .isDraft as $dr
  | [.state,.mergeable,(if $ci=="running" and (.mergeStateStatus=="BLOCKED" or .mergeStateStatus=="UNSTABLE") then "WAITCI" else .mergeStateStatus end),$ci,(.reviewDecision//""),(.reviews|length),(.comments|length),(if env.WATCH_PR_NOHEAD=="1" then "-" else .headRefOid[0:8] end),([.labels[].name|select(.!="devbox")]|sort|join(","))]|map(tostring)|join("/")+(if $dr then "/draft" else "" end)' 2>/dev/null) || exit 1
[ -n "$sig" ] || exit 1
# GitHub is still recomputing mergeability on an open PR: wait for the settled value, do not wake.
case "$sig" in OPEN/*/UNKNOWN/*) exit 1;; esac
[ "$sig" = "$(cat "$P.sig" 2>/dev/null)" ] && exit 1
echo "$sig" > "$P.sig"
exit 0
