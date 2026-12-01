#!/bin/sh
# Post-merge watch precheck for Vigia, for any ticket. Exit 0 wakes the bot, exit 1 stays silent.
# Usage: watch-merge.sh <key> <owner/repo> <merge sha> <merged at, ISO UTC>
# Wakes on a stage change: master CI red or done, train (first PR to `deployed` opened after the merge)
# opened, merged or closed, a train PR check failing or cancelled (sig gets /trainredN), push runs on the train merge commit start, fail or finish.
# After the train merge and before the bot writes <key>.live: every 10 min, to recheck production.
# After <key>.live (epoch seconds, written by the bot when production serves the change): every 15 min.
# Open train: sig gets /hold while it has the deploy-hold label and /cN with its commit count, so a hold removal
# or new commits joining wake the bot. The intentional 'Deploy hold' check is not counted as red.
# Train not merged 8 hours after the merge: one reminder. State: ~/.orca/bots/vigia/bin/<key>.*
[ $# -eq 4 ] || { echo "usage: $0 <key> <owner/repo> <sha> <merged-at>" >&2; exit 1; }
K=$1; R=$2; SHA=$3; AT=$4
D="$HOME/.orca/bots/vigia/bin"; P="$D/$K"; mkdir -p "$D"
now=$(date +%s)
tick() { b=$(( (now - $1) / $2 )); [ "$b" != "$(cat "$P.bucket" 2>/dev/null)" ] && { echo $b > "$P.bucket"; exit 0; }; }
# WATCH_MERGE_FAST=1: every 3 min for the first 20 min after the train merge and after .live (for a rollback line in the first minutes)
fast() { [ "${WATCH_MERGE_FAST:-0}" = 1 ] && [ $((now - $1)) -lt 1200 ]; }
if [ -f "$P.live" ]; then L=$(cat "$P.live"); if fast "$L"; then tick "$L" 180; else tick "$L" 900; fi; exit 1; fi
summ() { awk '{s[$1]++; c[$2]++} END{ if (NR==0) {print "none"; exit}
  if (c["failure"]||c["timed_out"]||c["startup_failure"]) {print "red"; exit}
  if (s["completed"]==NR) {print "done"; exit} print "running"}'; }
runs() { gh run list -R "$R" --commit "$1" --event push --limit 40 --json status,conclusion --jq '.[]|[.status,.conclusion]|@tsv' 2>/dev/null; }
m=$(runs "$SHA" | summ) || exit 1
t=$(gh pr list -R "$R" --base deployed --state all --limit 10 --json number,state,createdAt,mergeCommit --jq "[.[]|select(.createdAt>=\"$AT\")]|sort_by(.createdAt)|.[0]|select(.)|[.number,.state,(.mergeCommit.oid//\"\")]|@tsv" 2>/dev/null) || exit 1
tn=$(echo "$t" | cut -f1); ts=$(echo "$t" | cut -f2); tsha=$(echo "$t" | cut -f3)
d=none
[ -n "$tsha" ] && d=$(runs "$tsha" | summ)
f=0; h=""
if [ "$ts" = OPEN ]; then
  f=$(gh pr checks "$tn" -R "$R" --json name,bucket --jq '[.[]|select((.bucket=="fail" or .bucket=="cancel") and .name!="Deploy hold")]|length' 2>/dev/null)
  h=$(gh pr view "$tn" -R "$R" --json labels,commits --jq '(if any(.labels[];.name=="deploy-hold") then "/hold" else "" end)+"/c\(.commits|length)"' 2>/dev/null)
fi
sig="$m/${tn:-notrain}/${ts:-none}/$d"
[ "${f:-0}" -gt 0 ] && sig="$sig/trainred$f"
sig="$sig$h"
old=$(cat "$P.sig" 2>/dev/null || echo "running/notrain/none/none")
if [ "$sig" != "$old" ]; then echo "$sig" > "$P.sig"; exit 0; fi
if [ "$ts" = MERGED ]; then [ -f "$P.merged" ] || echo $now > "$P.merged"; M=$(cat "$P.merged"); if fast "$M"; then tick "$M" 180; else tick "$M" 600; fi; fi
at=$(date -d "$AT" +%s 2>/dev/null || echo $now)
[ "$now" -ge $((at + 28800)) ] && [ "$ts" != MERGED ] && [ ! -f "$P.stuck" ] && { touch "$P.stuck"; exit 0; }
exit 1
