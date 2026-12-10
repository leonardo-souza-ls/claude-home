#!/bin/sh
# RAM watch precheck for Vigia. Exit 0 wakes the bot, exit 1 stays silent.
# Usage: watch-ram.sh [min available MB, default 6144 (preflight RAM headroom rule)]
# Wakes once when MemAvailable drops below the floor, again only after it recovered and dropped again.
# State: ~/.orca/bots/vigia/bin/ram.low
M=${1:-6144}
D="$HOME/.orca/bots/vigia/bin"; mkdir -p "$D"
a=$(awk '/^MemAvailable:/{print int($2/1024)}' /proc/meminfo) || exit 1
if [ "$a" -lt "$M" ]; then
  [ -f "$D/ram.low" ] && exit 1
  echo "$a" > "$D/ram.low"; exit 0
fi
rm -f "$D/ram.low"; exit 1
