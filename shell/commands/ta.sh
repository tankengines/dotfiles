ta() {
  local session_name=${1:-${PWD##*/}}

  if [ -n "$TMUX" ]; then
    tmux switch-client -t "$session_name" 2>/dev/null || tmux new-session -d -s "$session_name" \; switch-client -t "$session_name"
  else
    tmux attach -t "$session_name" || tmux new -s "$session_name"
  fi
}

_ta_complete() {
  local cur="${COMP_WORDS[COMP_CWORD]}"
  local session

  COMPREPLY=()

  while IFS= read -r session; do
    [[ $session == "$cur"* ]] && COMPREPLY+=("$session")
  done < <(tmux list-sessions -F '#S' 2> /dev/null)
}

complete -F _ta_complete ta
