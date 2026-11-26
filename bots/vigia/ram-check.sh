#!/bin/sh
# RAM watch precheck for Vigia. Exit 0 wakes the bot, exit 1 stays silent.
# Trips on: host memory above 85 percent, Docker cgroup above 80 percent of its cap, or a new OOM kill in it.
awk '/^MemTotal:/{t=$2}/^MemAvailable:/{a=$2}END{exit !(t>0 && (t-a)/t>0.85)}' /proc/meminfo && exit 0
C=/sys/fs/cgroup/docker-limited.slice
[ -r "$C/memory.current" ] || exit 1
S="$HOME/.orca/bots/vigia/bin/.oom-seen"
k=$(awk '$1=="oom_kill"{print $2}' "$C/memory.events" 2>/dev/null); k=${k:-0}
seen=$(cat "$S" 2>/dev/null || echo 0)
if [ "$k" -gt "$seen" ]; then echo "$k" > "$S"; exit 0; fi
[ "$k" -lt "$seen" ] && echo "$k" > "$S"
max=$(cat "$C/memory.max"); cur=$(cat "$C/memory.current")
[ "$max" != max ] && [ "$cur" -gt $((max / 5 * 4)) ] && exit 0
exit 1
