#!/usr/bin/env bash
# Link each soul in this folder into the matching Orca bot folder.
# Run after the bots exist in Orca (a bot is created only from the Orca UI or from a bot's chat).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
BRAIN="$HOME/Projetos/Lawnstarter/brain"
BRAIN_BRIDGE="${BRAIN_BRIDGE:-maestro}"   # space-separated bot folder names
for d in "$here"/*/; do
  n="$(basename "$d")"; t="$HOME/.orca/bots/$n"
  if [ -d "$t" ]; then
    ln -sfn "$d/SOUL.md" "$t/SOUL.md"; echo "linked  $n"
    # Orca always starts a bot chat in the bot's own folder. Bots listed in BRAIN_BRIDGE
    # get brain's skills and MCP servers linked in, so they work as if started in brain.
    case " $BRAIN_BRIDGE " in *" $n "*) mkdir -p "$t/.claude"; ln -sfn "$BRAIN/.claude/commands" "$t/.claude/commands"; ln -sfn "$BRAIN/.mcp.json" "$t/.mcp.json"; echo "bridged $n -> brain";; esac
  else echo "missing $n (create the bot named '${n^}' in Orca first)"; fi
done
