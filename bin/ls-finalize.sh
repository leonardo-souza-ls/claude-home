#!/usr/bin/env bash
# ls-finalize.sh: last step of the machine flip (personal by default, LawnStarter only in LS folders).
# Run from a plain terminal with Orca, Chrome and every Claude session closed:
#   ~/Projetos/Lawnstarter/home/bin/ls-finalize.sh
# Safe to run twice: done steps report "already". Undo: ls-finalize.sh --rollback
# Log: ~/Projetos/Lawnstarter/home/work/flip-backup-2026-12-07/finalize.log
# Rule: ~/Projetos/Lawnstarter/home/vault/How-I-Work/Machine-Separation.md
set -uo pipefail

H="$HOME/Projetos/Lawnstarter/home"
B="$H/work/flip-backup-2026-12-07"
LOG="$B/finalize.log"
FLIP="$H/bin/ls-flip-claude"
ORCA_CMD="$H/bin/orca-claude-command.py"
SHIM_CLAUDE="$H/shim/claude"
ORCA_DB="$HOME/.config/orca/profiles/local-default/profile-state.db"
LS_DIR="$HOME/.claude-ls"
EMAIL_LS="leonardo.souza@lawnstarter.com"
EMAIL_ME="leonardo.lpds@gmail.com"
GH_LS="leonardo-souza-ls"
GH_ME="LeonardoLpds"
TS=$(date +%Y%m%d-%H%M%S)
transition_links=("$HOME/.aws/config" "$HOME/.aws/credentials" "$HOME/.kube/config" "$HOME/.tsh" "$HOME/.docker/config.json" "$HOME/.local/bin/gh")

mkdir -p "$B"; chmod 700 "$B"
exec > >(tee -a "$LOG") 2>&1
declare -a SUMMARY=()
MANUAL_ORCA=0

ok()   { echo "OK   $*"; SUMMARY+=("OK   $*"); }
fail() { echo "FAIL $*"; SUMMARY+=("FAIL $*"); }
info() { echo "     $*"; }
mask() { sed -E 's/(api-key: *|Secret: *|Id: *)([^ ]{0,4})[^ ]*/\1\2****/g'; }

finish() {
  echo
  echo "== Summary"
  printf '%s\n' "${SUMMARY[@]}"
  echo
  if printf '%s\n' "${SUMMARY[@]}" | grep -qE '^FAIL [1-4] '; then
    echo "== Stopped. The failed step was rolled back. Fix the FAIL line above, then run again: $H/bin/ls-finalize.sh"
    echo "Log: $LOG"
    return
  fi
  echo "== You do by hand"
  local n=1
  if [ "$MANUAL_ORCA" = 1 ]; then
    echo "$n. Orca: Settings > Agents > Claude > Command = $SHIM_CLAUDE"; n=$((n+1))
  fi
  echo "$n. New terminal in ~ : run 'claude', log in with the PERSONAL account, reinstall the personal plugins you want. /status must not show LawnStarter."; n=$((n+1))
  echo "$n. Open Orca. Start Claude in ~/Projetos/Lawnstarter/brain and in ~/.orca/bots/maestro: /status shows the LawnStarter account and base URL aigw.lawnstarter.com; status line shows 'Lawnstarter gw'."
  echo
  echo "Rollback: $H/bin/ls-finalize.sh --rollback   (then, for the rest of the flip: $B/rollback.sh)"
  echo "Log: $LOG"
}

# ---------- step 1: nothing running ----------
running_list() {
  local p exe name
  for p in /proc/[0-9]*; do
    [ "${p#/proc/}" = "$$" ] && continue
    exe=$(readlink "$p/exe" 2>/dev/null) || continue
    name=$(basename "$exe")
    case "$exe" in
      "$HOME/.local/share/claude/versions/"*|*/claude) echo "${p#/proc/} claude ($exe)" ;;
    esac
    case "$name" in
      orca-ide|orca-sidecar|orca-terminal-host|orca-provider-exec|orcad) echo "${p#/proc/} orca ($exe)" ;;
    esac
  done
}
step1() {
  local r; r=$(running_list)
  if [ -n "$r" ]; then
    fail "1 nothing running: close Orca, Chrome and every Claude session first. Still running:"
    echo "$r" | sed 's/^/     /'
    return 1
  fi
  ok "1 nothing running"
}

# ---------- step 2: Claude cutover ----------
step2() {
  if [ -e "$LS_DIR/.flipped" ]; then ok "2 Claude cutover (already done)"; return 0; fi
  local out rc
  out=$("$FLIP" --keep-transition 2>&1); rc=$?
  echo "$out" | sed -n '1,/^Next steps:/p' | grep -v '^Next steps:' | mask | sed 's/^/     /'
  local why=""
  [ $rc -eq 0 ] || why="ls-flip-claude exit $rc: $(echo "$out" | tail -1)"
  [ -z "$why" ] && [ ! -f "$LS_DIR/.claude.json" ] && why="$LS_DIR/.claude.json missing"
  [ -z "$why" ] && [ ! -f "$HOME/.claude/settings.json" ] && why="personal ~/.claude/settings.json missing"
  [ -z "$why" ] && ! jq -e '.env.ANTHROPIC_BASE_URL | test("aigw")' "$LS_DIR/settings.json" >/dev/null 2>&1 \
    && why="LS settings.json has no gateway base URL"
  if [ -n "$why" ]; then
    fail "2 Claude cutover: $why"
    if [ -d "$LS_DIR" ]; then
      info "rolling back step 2..."
      "$FLIP" --rollback 2>&1 | sed 's/^/     /'
    fi
    return 1
  fi
  ok "2 Claude cutover (~/.claude-ls = LS, ~/.claude = personal)"
}

# ---------- step 3: Orca Claude command -> shim ----------
step3() {
  if [ ! -f "$ORCA_DB" ]; then
    MANUAL_ORCA=1; ok "3 Orca Claude command: settings DB not found, set it by hand (listed below)"; return 0
  fi
  local out rc bk="$B/orca-profile-state.$TS.db"
  out=$(python3 "$ORCA_CMD" "$ORCA_DB" set "$SHIM_CLAUDE" "$bk" 2>&1); rc=$?
  case $rc in
    0) if [ "$out" = unchanged ]; then ok "3 Orca Claude command (already $SHIM_CLAUDE)"
       else ok "3 Orca Claude command = $SHIM_CLAUDE ($out; backup $bk)"; fi ;;
    3) MANUAL_ORCA=1; ok "3 Orca Claude command: not set automatically ($out), set it by hand (listed below)" ;;
    *) fail "3 Orca Claude command: $out"
       if [ -f "$bk" ]; then
         info "rolling back step 3 from $bk..."
         python3 -c 'import sqlite3,sys; s=sqlite3.connect(sys.argv[1]); d=sqlite3.connect(sys.argv[2]); s.backup(d)' "$bk" "$ORCA_DB" \
           && info "restored" || info "restore FAILED: copy $bk over $ORCA_DB by hand"
       fi
       return 1 ;;
  esac
}

# ---------- step 4: remove transition pieces ----------
step4() {
  local bk="$B/transition.$TS"; mkdir -p "$bk"
  cp -a "$HOME/.bashrc" "$bk/bashrc"
  : > "$bk/links.tsv"
  local l err=""
  for l in "${transition_links[@]}"; do
    [ -L "$l" ] && printf '%s\t%s\n' "$l" "$(readlink "$l")" >> "$bk/links.tsv"
  done
  if ! grep -q '# >>> ls-transition >>>' "$HOME/.bashrc" && [ ! -s "$bk/links.tsv" ]; then
    rm -rf "$bk"; ok "4 transition pieces (already removed)"; return 0
  fi
  for l in "${transition_links[@]}"; do
    if [ -L "$l" ]; then rm "$l" || err="cannot remove $l"; fi
  done
  python3 - "$HOME/.bashrc" <<'PY' || err="${err:+$err; }bashrc edit failed"
import re, sys
p = sys.argv[1]; s = open(p).read()
s = re.sub(r'# >>> ls-transition >>>.*?# <<< ls-transition <<<\n', '', s, flags=re.S)
open(p, 'w').write(s)
PY
  bash -n "$HOME/.bashrc" 2>/dev/null || err="${err:+$err; }bashrc syntax error after edit"
  grep -q 'ls-transition' "$HOME/.bashrc" && err="${err:+$err; }bashrc block still there"
  for l in "${transition_links[@]}"; do [ -L "$l" ] && err="${err:+$err; }$l still a link"; done
  if [ -n "$err" ]; then
    fail "4 transition pieces: $err"
    info "rolling back step 4 from $bk..."
    cp -a "$bk/bashrc" "$HOME/.bashrc"
    while IFS=$'\t' read -r l t; do [ -e "$l" ] || [ -L "$l" ] || ln -s "$t" "$l"; done < "$bk/links.tsv"
    return 1
  fi
  ok "4 transition pieces removed (bashrc block, $(wc -l < "$bk/links.tsv") links; backup $bk)"
}

# ---------- step 5: check matrix ----------
pick_worktree() { # $1 = ls|personal
  local w g
  for w in "$HOME"/orca/workspaces/*/*/; do
    w=${w%/}; [ -e "$w/.git" ] || continue
    g=$(git -C "$w" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || continue
    case "$g/" in "$HOME/Projetos/Lawnstarter/"*) [ "$1" = ls ] && { echo "$w"; return; } ;;
                  *) [ "$1" = personal ] && { echo "$w"; return; } ;; esac
  done
}
pick_ls_repo() {
  local r
  for r in "$HOME/Projetos/Lawnstarter/api.lawnstarter.com" "$HOME"/Projetos/Lawnstarter/*/; do
    r=${r%/}; [ -d "$r/.git" ] && [ "$(basename "$r")" != home ] && { echo "$r"; return; }
  done
}

# Prints: email|gh|ssh|awsfile|ghtoken|cfgdir|baseurl  (run inside the target shell)
ROW_FN='row() {
  local ghu ssh_u awsf
  ghu=$(timeout --foreground 20 gh api user -q .login </dev/null 2>/dev/null) || ghu=-
  ghu=$(printf "%s" "$ghu" | head -1 | tr -d "|")
  ssh_u=$(timeout --foreground 15 ssh -o BatchMode=yes -T git@github.com </dev/null 2>&1 | sed -n "s/^Hi \([^!]*\)!.*/\1/p")
  awsf=$(timeout --foreground 20 aws configure list </dev/null 2>/dev/null | awk "/shared-credentials-file|config-file/{f=\$NF} END{print (f?f:\"none\")}")
  printf "ROW|%s|%s|%s|%s|%s|%s|%s\n" "$(git config user.email 2>/dev/null || echo -)" "$ghu" "${ssh_u:--}" "${awsf:-none}" \
    "$(printenv GH_TOKEN >/dev/null && echo set || echo unset)" "$(printenv CLAUDE_CONFIG_DIR || echo unset)" "$(printenv ANTHROPIC_BASE_URL || echo unset)"
}'

run_interactive_row() { # $1 dir: a login + interactive bash (rc files, direnv hook), like a terminal
  printf '%s\n' "set +H" "$ROW_FN" "cd '$1' || exit 1" "row" "exit" \
    | env -i HOME="$HOME" USER="$USER" TERM=dumb SSH_AUTH_SOCK="${SSH_AUTH_SOCK:-}" PATH=/usr/local/bin:/usr/bin:/bin \
      timeout --foreground 120 bash -il 2>/dev/null | grep '^ROW|' | tail -1
}

step5() {
  local -a names dirs kinds
  local lsr lsw pw
  lsr=$(pick_ls_repo); lsw=$(pick_worktree ls); pw=$(pick_worktree personal)
  names=(home pessoal-home ls-repo ls-worktree maestro capitao personal-worktree)
  dirs=("$HOME" "$HOME/Projetos/Pessoal/home" "$lsr" "$lsw" "$HOME/.orca/bots/maestro" "$HOME/.orca/bots/capitao" "$pw")
  kinds=(me me ls ls ls me me)
  local bad=0 mode i
  local probe; probe=$(mktemp -d); ln -s "$H/shim/ls-shim" "$probe/printenv"
  for mode in interactive shim; do
    echo
    echo "== Matrix ($mode)"
    echo "| folder | path | git email | gh user | ssh github.com | AWS config | GH_TOKEN | CLAUDE_CONFIG_DIR | ANTHROPIC_BASE_URL | result |"
    echo "|---|---|---|---|---|---|---|---|---|---|"
    for i in "${!names[@]}"; do
      local d=${dirs[$i]} k=${kinds[$i]} r em gh sh aw tok cfg url why=""
      if [ -z "$d" ] || [ ! -d "$d" ]; then
        echo "| ${names[$i]} | (none found) | | | | | | | | SKIP |"; continue
      fi
      if [ "$mode" = shim ]; then
        # Orca-like launch: non-interactive, no rc files, shim first in PATH. printenv goes through
        # the shim (probe link) so it shows the env a shimmed tool (claude, gh...) gets.
        r=$(cd "$d" && env -i HOME="$HOME" USER="$USER" SSH_AUTH_SOCK="${SSH_AUTH_SOCK:-}" \
          PATH="$probe:$H/shim:$HOME/.local/bin:$HOME/.nvm/versions/node/v22.18.0/bin:/usr/local/bin:/usr/bin:/bin" \
          timeout 120 bash -c "$ROW_FN; row" 2>/dev/null | grep '^ROW|' | tail -1)
      else
        r=$(run_interactive_row "$d")
      fi
      IFS='|' read -r _ em gh sh aw tok cfg url <<< "$r"
      [ -z "$r" ] && why="no output"
      if [ "$k" = ls ]; then
        case "${names[$i]}" in maestro) ;; *) [ "$em" = "$EMAIL_LS" ] || why="$why email" ;; esac
        [ "$gh" = "$GH_LS" ] || why="$why gh"
        case "$aw" in *"/home/state/aws/"*) ;; *) why="$why aws" ;; esac
        [ "$tok" = set ] || why="$why GH_TOKEN"
        [ "$cfg" = "$LS_DIR" ] || why="$why CLAUDE_CONFIG_DIR"
        case "$url" in *aigw.lawnstarter.com*) ;; *) why="$why ANTHROPIC_BASE_URL" ;; esac
      else
        [ "$em" = "$EMAIL_ME" ] || why="$why email"
        [ "$gh" = "$GH_ME" ] || why="$why gh"
        case "$aw" in *"/home/state/aws/"*) why="$why aws" ;; esac
        [ "$tok" = unset ] || why="$why GH_TOKEN"
        [ "$cfg" = "$LS_DIR" ] && why="$why CLAUDE_CONFIG_DIR"
        case "$url" in *aigw.lawnstarter.com*) why="$why ANTHROPIC_BASE_URL" ;; esac
      fi
      [ "$sh" = "$GH_ME" ] || why="$why ssh"
      local res=OK; [ -n "$why" ] && { res="FAIL:$why"; bad=1; }
      echo "| ${names[$i]} | ${d/#$HOME/~} | $em | $gh | $sh | ${aw/#$HOME/~} | $tok | ${cfg/#$HOME/~} | $url | $res |"
    done
  done
  rm -rf "$probe"

  echo
  echo "== ssh github-ls (LS key)"
  local sl; sl=$(timeout 15 ssh -o BatchMode=yes -T git@github-ls </dev/null 2>&1 | sed -n 's/^Hi \([^!]*\)!.*/\1/p')
  echo "     github-ls user: ${sl:--}"; [ "$sl" = "$GH_LS" ] || bad=1

  echo
  echo "== LS Claude settings ($LS_DIR/settings.json), secrets masked"
  if [ -f "$LS_DIR/settings.json" ]; then
    jq -r '.env | to_entries[] | select(.key|test("ANTHROPIC|ENABLE_TOOL_SEARCH|_CLAUDE_CODE")) | "     \(.key)=\(.value|tostring|gsub("\n";" / "))"' \
      "$LS_DIR/settings.json" | mask
    jq -e '.env.ANTHROPIC_BASE_URL|test("aigw.lawnstarter.com")' "$LS_DIR/settings.json" >/dev/null || bad=1
    jq -e '.env.ANTHROPIC_CUSTOM_HEADERS|test("x-litellm-api-key")' "$LS_DIR/settings.json" >/dev/null || bad=1
    jq -e '.env|has("_CLAUDE_CODE_ASSUME_FIRST_PARTY_BASE_URL")|not' "$LS_DIR/settings.json" >/dev/null || bad=1
    echo "     account: $(jq -r '.oauthAccount | "\(.organizationName // "-") / \(.emailAddress // "-")"' "$LS_DIR/.claude.json" 2>/dev/null)"
    echo "     statusLine: $(jq -r '.statusLine.command // "-"' "$LS_DIR/settings.json")"
  else
    echo "     missing"; bad=1
  fi
  echo "== Personal Claude (~/.claude): $(ls -A "$HOME/.claude" 2>/dev/null | tr '\n' ' ')"
  [ -f "$HOME/.claude.json" ] && echo "     ~/.claude.json account: $(jq -r '.oauthAccount.emailAddress // "none yet"' "$HOME/.claude.json")"
  echo "== Orca Claude command: $(python3 "$ORCA_CMD" "$ORCA_DB" get 2>/dev/null || echo '?')"

  if [ $bad = 0 ]; then ok "5 check matrix: all green"; else fail "5 check matrix: see FAIL rows above"; fi
}

# ---------- rollback ----------
rollback() {
  echo "== ls-finalize --rollback $(date -Is)"
  step1 || { finish; exit 1; }
  local out rc
  out=$(python3 "$ORCA_CMD" "$ORCA_DB" clear "$B/orca-profile-state.rollback.$TS.db" 2>&1); rc=$?
  [ $rc -eq 0 ] && ok "Orca Claude command cleared ($out)" || ok "Orca Claude command: $out (clear it by hand if set)"
  if [ -d "$LS_DIR" ]; then
    # ls-flip-claude --rollback restores the pre-flip bashrc (with the transition block) and the links.
    if "$FLIP" --rollback 2>&1 | sed 's/^/     /'; then ok "Claude cutover rolled back"; else fail "Claude cutover rollback"; fi
  else
    ok "Claude cutover: nothing to roll back"
  fi
  echo; printf '%s\n' "${SUMMARY[@]}"
  echo "Rest of the flip: $B/rollback.sh"
}

echo
echo "================ ls-finalize $(date -Is) ================"
case "${1:-}" in
  --rollback) rollback; exit 0 ;;
  "") ;;
  *) echo "usage: $0 [--rollback]"; exit 2 ;;
esac

step1 || { finish; exit 1; }
step2 || { finish; exit 1; }
step3 || { finish; exit 1; }
step4 || { finish; exit 1; }
step5
finish
