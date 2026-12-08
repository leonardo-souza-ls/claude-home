#!/usr/bin/env bash
# Link every personal skill in home/claude/skills into $CLAUDE_CONFIG_DIR/skills (default ~/.claude/skills), drop dead links.
src="$HOME/Projetos/Lawnstarter/home/claude/skills"; dst="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills"
for d in "$src"/*/; do d="${d%/}"; [ -f "$d/SKILL.md" ] && ln -sfn "$d" "$dst/$(basename "$d")"; done
for l in "$dst"/*; do [ -L "$l" ] && [ ! -e "$l" ] && rm "$l"; done
exit 0
