#!/usr/bin/env bash
# Link each soul and skill in this folder into the matching Orca bot folder.
# Run after the bots exist in Orca (a bot is created only from the Orca UI or from a bot's chat).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
for d in "$here"/*/; do
  d="${d%/}"; n="$(basename "$d")"; t="$HOME/.orca/bots/$n"
  if [ ! -d "$t" ]; then echo "missing $n (create the bot named '${n^}' in Orca first)"; continue; fi
  ln -sfn "$d/SOUL.md" "$t/SOUL.md"
  for s in "$d"/skills/*/; do
    [ -d "$s" ] || continue
    s="${s%/}"; mkdir -p "$t/skills"; ln -sfn "$s" "$t/skills/$(basename "$s")"
  done
  echo "linked  $n"
done
