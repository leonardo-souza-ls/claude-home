#!/bin/sh
# New workflow run watch precheck for Vigia. Exit 0 wakes the bot, exit 1 stays silent.
# Usage: watch-newrun.sh <key> <owner/repo> <since, ISO UTC> <run name regex> [branch]
# Wakes when a run created at or after <since>, whose name matches the regex (jq test, case-insensitive),
# has completed and was not seen before. For 'tell me how the next <workflow> run ends' on repos with no PR to watch.
# State: ~/.orca/bots/vigia/bin/<key>.seen (one run id per line)
[ $# -ge 4 ] || { echo "usage: $0 <key> <owner/repo> <since> <name-regex> [branch]" >&2; exit 1; }
K=$1; R=$2; AT=$3; RX=$4; B=${5:-}
D="$HOME/.orca/bots/vigia/bin"; P="$D/$K"; mkdir -p "$D"; touch "$P.seen"
ids=$(gh run list -R "$R" ${B:+--branch "$B"} --limit 60 --json databaseId,name,status,createdAt \
  --jq "[.[]|select(.status==\"completed\" and .createdAt>=\"$AT\" and (.name|test(\"$RX\";\"i\")))|.databaseId]|.[]" 2>/dev/null) || exit 1
new=0
for i in $ids; do grep -qx "$i" "$P.seen" || { echo "$i" >> "$P.seen"; new=1; }; done
[ "$new" = 1 ] && exit 0
exit 1
