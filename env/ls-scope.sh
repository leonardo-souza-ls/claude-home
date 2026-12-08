# ls_in_scope [dir]: true when dir (default $PWD) is LawnStarter (LS) work:
#   under ~/Projetos/Lawnstarter/, or a git worktree whose main repo is there,
#   or one of the LS Orca bot folders. Everything else is personal.
# Plain sh. Used by the shim (home/shim/ls-shim). Rule: vault How-I-Work/Machine-Separation.md
ls_in_scope() {
  _ls_d=${1:-$PWD}
  case "$_ls_d/" in
    "$HOME/Projetos/Lawnstarter/"*) return 0 ;;
    "$HOME/.orca/bots/maestro/"*|"$HOME/.orca/bots/escriba/"*|"$HOME/.orca/bots/juiz/"*|\
    "$HOME/.orca/bots/vigia/"*|"$HOME/.orca/bots/zelador/"*|"$HOME/.orca/bots/auditor/"*) return 0 ;;
  esac
  _ls_g=$(git -C "$_ls_d" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || return 1
  case "$_ls_g/" in "$HOME/Projetos/Lawnstarter/"*) return 0 ;; esac
  return 1
}
