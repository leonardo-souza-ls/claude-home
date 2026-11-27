#!/bin/sh
# Time-box watch precheck for Vigia (flag turn-on, soak checks with no GitHub stage to poll).
# Exit 0 wakes the bot, exit 1 stays silent.
# Usage: watch-tick.sh <key> <start epoch> <interval seconds> <total seconds>
# Wakes once per interval from start until start+total, then once more at the end (writes <key>.end).
# State: ~/.orca/bots/vigia/bin/<key>.tick, <key>.end
[ $# -eq 4 ] || { echo "usage: $0 <key> <start-epoch> <interval-s> <total-s>" >&2; exit 1; }
K=$1; S=$2; I=$3; T=$4
D="$HOME/.orca/bots/vigia/bin"; P="$D/$K"; mkdir -p "$D"
now=$(date +%s)
[ -f "$P.end" ] && exit 1
if [ "$now" -ge $((S + T)) ]; then date +%s > "$P.end"; exit 0; fi
b=$(( (now - S) / I ))
[ "$b" != "$(cat "$P.tick" 2>/dev/null)" ] && { echo "$b" > "$P.tick"; exit 0; }
exit 1
