#!/bin/sh
# PR watch precheck for Vigia, for repos the Orca GitHub app does not reach. Exit 0 wakes the bot, exit 1 stays silent.
# Usage: watch-pr.sh <owner/repo> <number>
# Wakes when the PR signature changes: state, mergeable, mergeStateStatus (BEHIND, DIRTY, CLEAN...),
# checks summary (running/red/green), review decision, review or comment count.
# State: ~/.orca/bots/vigia/bin/pr-<owner>-<repo>-<n>.sig
[ $# -eq 2 ] || { echo "usage: $0 <owner/repo> <number>" >&2; exit 1; }
R=$1; N=$2
D="$HOME/.orca/bots/vigia/bin"; mkdir -p "$D"
P="$D/pr-$(echo "$R" | tr / -)-$N"
sig=$(gh pr view "$N" -R "$R" --json state,mergeable,mergeStateStatus,reviewDecision,reviews,comments,statusCheckRollup --jq '
  [.statusCheckRollup[]|(.conclusion//.state//"")|ascii_upcase] as $c
  | (if ($c|length)==0 then "none"
     elif ($c|map(select(.=="FAILURE" or .=="ERROR" or .=="TIMED_OUT" or .=="CANCELLED" or .=="STARTUP_FAILURE"))|length)>0 then "red"
     elif ($c|map(select(.=="" or .=="PENDING" or .=="IN_PROGRESS" or .=="QUEUED" or .=="EXPECTED"))|length)>0 then "running"
     else "green" end) as $ci
  | [.state,.mergeable,.mergeStateStatus,$ci,(.reviewDecision//""),(.reviews|length),(.comments|length)]|map(tostring)|join("/")' 2>/dev/null) || exit 1
[ -n "$sig" ] || exit 1
[ "$sig" = "$(cat "$P.sig" 2>/dev/null)" ] && exit 1
echo "$sig" > "$P.sig"
exit 0
