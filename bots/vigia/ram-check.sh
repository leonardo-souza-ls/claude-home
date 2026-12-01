#!/bin/sh
# RAM watch precheck for Vigia. Exit 0 wakes the bot, exit 1 stays silent.
# Trips on:
#  - host MemAvailable under 6 GiB (once per drop; re-arms when back over 7 GiB)
#  - host swap under 1 GiB free (once per drop; re-arms over 2 GiB)
#  - host slow: memory PSI some avg60 above 20 or cpu PSI some avg60 above 60
#  - Docker cgroup docker-limited.slice above 80 percent of its cap, or a new OOM kill in it
#  - a new forbidden process (rule 2026-11-27: no Docker, backyard or local tests):
#    a running Docker container, or jest, stryker, phpstan, phpunit, pest, paratest, artisan test, quality gate
#    State of seen PIDs: ~/.orca/bots/vigia/bin/.ram-seen-pids, so each process wakes once.
D="$HOME/.orca/bots/vigia/bin"; mkdir -p "$D"
avail=$(awk '/^MemAvailable:/{print int($2/1024)}' /proc/meminfo)
if [ "$avail" -lt 6144 ]; then
  [ -f "$D/.ram-low" ] || { touch "$D/.ram-low"; exit 0; }
elif [ "$avail" -gt 7168 ]; then rm -f "$D/.ram-low"; fi
# swap nearly full: under 1 GiB free of a real swap (once per drop; re-arms when back over 2 GiB)
st=$(awk '/^SwapTotal:/{print int($2/1024)}' /proc/meminfo); sf=$(awk '/^SwapFree:/{print int($2/1024)}' /proc/meminfo)
if [ "${st:-0}" -gt 0 ]; then
  if [ "$sf" -lt 1024 ]; then [ -f "$D/.swap-low" ] || { touch "$D/.swap-low"; exit 0; }
  elif [ "$sf" -gt 2048 ]; then rm -f "$D/.swap-low"; fi
fi
awk '/^some/{split($3,a,"="); if(a[2]+0>20) exit 0; exit 1}' /proc/pressure/memory 2>/dev/null && exit 0
awk '/^some/{split($3,a,"="); if(a[2]+0>60) exit 0; exit 1}' /proc/pressure/cpu 2>/dev/null && exit 0
# forbidden processes: pid list now
now=$(
  { docker ps -q 2>/dev/null | sed 's/^/c:/'
    # shells and agent CLIs only carry these words in their arguments (a prompt, a grep); they are not the tool itself
    for p in $(pgrep -f -i 'jest|stryker|phpstan|phpunit|paratest|vendor/bin/pest|artisan test|run_gate|quality-gate' 2>/dev/null); do
      case "$(cat /proc/$p/comm 2>/dev/null)" in bash|sh|dash|zsh|pgrep|grep|rg|orca|claude|codex|git|gh|cat|sed|awk|python3|"") ;; *) echo "p:$p";; esac
    done
  } | sort -u)
seen=$(cat "$D/.ram-seen-pids" 2>/dev/null)
echo "$now" > "$D/.ram-seen-pids"
new=$(printf '%s\n' "$now" | grep -v '^$' | grep -vxF -f /dev/fd/3 3<<EOF
$seen
EOF
)
[ -n "$new" ] && exit 0
C=/sys/fs/cgroup/docker.slice/docker-limited.slice
[ -r "$C/memory.current" ] || exit 1
S="$D/.oom-seen"
k=$(awk '$1=="oom_kill"{print $2}' "$C/memory.events" 2>/dev/null); k=${k:-0}
s=$(cat "$S" 2>/dev/null || echo 0)
if [ "$k" -gt "$s" ]; then echo "$k" > "$S"; exit 0; fi
[ "$k" -lt "$s" ] && echo "$k" > "$S"
max=$(cat "$C/memory.max"); cur=$(cat "$C/memory.current")
[ "$max" != max ] && [ "$cur" -gt $((max / 5 * 4)) ] && exit 0
exit 1
