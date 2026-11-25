#!/usr/bin/env bash
# Link each soul in this folder into the matching Orca bot folder.
# Run after the bots exist in Orca (a bot is created only from the Orca UI or from a bot's chat).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
for d in "$here"/*/; do
  n="$(basename "$d")"; t="$HOME/.orca/bots/$n"
  if [ -d "$t" ]; then ln -sfn "$d/SOUL.md" "$t/SOUL.md"; echo "linked  $n"; else echo "missing $n (create the bot named '${n^}' in Orca first)"; fi
done
