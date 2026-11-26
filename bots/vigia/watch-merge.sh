#!/bin/sh
# Post-merge watch precheck for Vigia, for any ticket. Exit 0 wakes the bot, exit 1 stays silent.
# Usage: watch-merge.sh <key> <owner/repo> <merge sha> <merged at, ISO UTC>
# Wakes on a stage change: master CI red or done, train (first PR to `deployed` opened after the merge)
# opened, merged or closed, push runs on the train merge commit start, fail or finish.
# After the train merge and before the bot writes <key>.live: every 10 min, to recheck production.
# After <key>.live (epoch seconds, written by the bot when production serves the change): every 15 min.
# Train not merged 8 hours after the merge: one reminder. State: ~/.orca/bots/vigia/bin/<key>.*
[ $# -eq 4 ] || { echo "usage: $0 <key> <owner/repo> <sha> <merged-at>" >&2; exit 1; }
K=$1; R=$2; SHA=$3; AT=$4
D="$HOME/.orca/bots/vigia/bin"; P="$D/$K"; mkdir -p "$D"
now=$(date +%s)
tick() { b=$(( (now - $1) / $2 )); [ "$b" != "$(cat "$P.bucket" 2>/dev/null)" ] && { echo $b > "$P.bucket"; exit 0; }; }
if [ -f "$P.live" ]; then tick "$(cat "$P.live")" 900; exit 1; fi
summ() { awk '{s[$1]++; c[$2]++} END{ if (NR==0) {print "none"; exit}
  if (c["failure"]||c["timed_out"]||c["startup_failure"]) {print "red"; exit}
  if (s["completed"]==NR) {print "done"; exit} print "running"}'; }
runs() { gh run list -R "$R" --commit "$1" --event push --limit 40 --json status,conclusion --jq '.[]|[.status,.conclusion]|@tsv' 2>/dev/null; }
m=$(runs "$SHA" | summ) || exit 1
t=$(gh pr list -R "$R" --base deployed --state all --limit 10 --json number,state,createdAt,mergeCommit --jq "[.[]|select(.createdAt>=\"$AT\")]|sort_by(.createdAt)|.[0]|select(.)|[.number,.state,(.mergeCommit.oid//\"\")]|@tsv" 2>/dev/null) || exit 1
tn=$(echo "$t" | cut -f1); ts=$(echo "$t" | cut -f2); tsha=$(echo "$t" | cut -f3)
d=none
[ -n "$tsha" ] && d=$(runs "$tsha" | summ)
sig="$m/${tn:-notrain}/${ts:-none}/$d"
old=$(cat "$P.sig" 2>/dev/null || echo "running/notrain/none/none")
if [ "$sig" != "$old" ]; then echo "$sig" > "$P.sig"; exit 0; fi
if [ "$ts" = MERGED ]; then [ -f "$P.merged" ] || echo $now > "$P.merged"; tick "$(cat "$P.merged")" 600; fi
at=$(date -d "$AT" +%s 2>/dev/null || echo $now)
[ "$now" -ge $((at + 28800)) ] && [ "$ts" != MERGED ] && [ ! -f "$P.stuck" ] && { touch "$P.stuck"; exit 0; }
exit 1
