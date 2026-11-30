#!/bin/sh
# GitHub Actions run watch precheck for Vigia, for repos the Orca GitHub app does not reach. Exit 0 wakes the bot, exit 1 stays silent.
# Usage: watch-run.sh <owner/repo> <run id | sha:<full or short sha>> [hold seconds]
# sha:<sha> waits until every Actions run on that commit has completed.
# Wakes once when the run completes. With hold seconds: wakes once more that long after completion
# (for a post-apply or post-deploy soak check). State: ~/.orca/bots/vigia/bin/run-<id>.*
[ $# -ge 2 ] || { echo "usage: $0 <owner/repo> <run id> [hold seconds]" >&2; exit 1; }
R=$1; ID=$2; H=${3:-0}
D="$HOME/.orca/bots/vigia/bin"; P="$D/run-$(echo "$ID" | tr : -)"; mkdir -p "$D"
now=$(date +%s)
if [ -f "$P.done" ]; then
  [ "$H" -gt 0 ] && [ ! -f "$P.held" ] && [ "$now" -ge $(( $(cat "$P.done") + H )) ] && { touch "$P.held"; exit 0; }
  exit 1
fi
case "$ID" in
  sha:*) s=$(gh run list -R "$R" -L 50 --json headSha,status --jq "[.[]|select(.headSha|startswith(\"${ID#sha:}\"))]|if length==0 then \"none\" elif all(.status==\"completed\") then \"completed\" else \"running\" end" 2>/dev/null) || exit 1 ;;
  *) s=$(gh run view "$ID" -R "$R" --json status --jq .status 2>/dev/null) || exit 1 ;;
esac
[ "$s" = completed ] || exit 1
echo "$now" > "$P.done"
exit 0
