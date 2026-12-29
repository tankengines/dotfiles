export TERM=xterm-256color

export HISTSIZE=-1
export HISTFILESIZE=-1
if command -v "hx" >/dev/null 2>&1; then
  export EDITOR=hx
fi

# Thanks, Tim
if [[ "$OSTYPE" == "darwin"* ]]; then
  export BASH_SILENCE_DEPRECATION_WARNING=1
fi

# Golang
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
  export PATH=$PATH:/usr/local/go/bin
elif [[ "$OSTYPE" == "darwin"* ]]; then
  export PATH=$PATH:$(go env GOPATH)/bin
fi

# OCaml
test -r "${HOME}/.opam/opam-init/init.sh" && . "${HOME}/.opam/opam-init/init.sh" > /dev/null 2> /dev/null || true

# .NET
test -r "${HOME}/.dotnet/tools" && export PATH="$PATH:$HOME/.dotnet/tools"

# Janet
if command -v janet >/dev/null 2>&1; then
  export JANET_TREE="$HOME/.local/share/janet"
  export JANET_PATH="$HOME/.local/share/janet/lib" # otherwise it reads from Nix store path. also, remember to add "/run/current-system/sw/bin/janet" shebang to top of LSP in bin/ 
  export PATH=$PATH:$HOME/.local/share/janet/bin
fi

test -r "${HOME}/bin" && export PATH="$PATH:$HOME/bin"

C_RESET='\[\e[0m\]'
C_BOLD='\[\e[1m\]'
C_WHITE='\[\e[37m\]'
C_RED='\[\e[31m\]'
C_GREEN='\[\e[32m\]'
C_YELLOW='\[\e[33m\]'
C_BLUE='\[\e[34m\]'
C_MAGENTA='\[\e[35m\]'
C_CYAN='\[\e[36m\]'

for file in $HOME/dotfiles/shell/commands/*.sh; do
	source "$file"
done
alias ls="ls -G --color=auto"
alias ssh="TERM=xterm-256color ssh -o ServerAliveInterval=60"
alias t="todo.sh"
alias i="grep -i"
alias gs="git status"
alias gcm="git commit -m"
alias gd="git diff"
alias gdlc="git diff --shortstat HEAD"
if [ -x /run/wrappers/bin/sudo ]; then
  alias iamverysure="/run/wrappers/bin/sudo"
  alias sudo="echo Are you sure? If so, run: iamverysure"
elif [ -x /usr/bin/sudo ]; then
  alias iamverysure="/usr/bin/sudo"
  alias sudo="echo Are you sure? If so, run: iamverysure"
fi

if [ -x /run/current-system/sw/bin/claude ] && command -v bwrap >/dev/null 2>&1; then
  plaude() {
    sandbox \
      --bind "$HOME/.claude" "$HOME/.claude" \
      --bind "$HOME/.claude.json" "$HOME/.claude.json" \
      -- /run/current-system/sw/bin/claude --permission-mode plan "$@"
  }
  alias claude="echo Run claude in a sandbox using plaude. && false"
fi
if [ -x /run/current-system/sw/bin/opencode ] && command -v bwrap >/dev/null 2>&1; then
  ocode() {
    local cfg="$HOME/.config/opencode" ro=() mode=() link target
    # Config files are symlinks into ~/dotfiles; expose their targets read-only.
    while IFS= read -r -d '' link; do
      target=$(readlink -f -- "$link")
      [[ -e $target ]] && ro+=(--ro-bind "$target" "$target")
    done < <(find "$cfg" -type l -print0)
    # TUI gets a private server inside this sandbox; the shared background
    # service would only see the project of whichever sandbox started it.
    [[ $# -eq 0 || $1 == -* || -d $1 ]] && mode=(--standalone)

    sandbox \
  	--bind "$cfg" "$cfg" \
  	--bind "$HOME/.local/share/opencode" "$HOME/.local/share/opencode" \
  	--bind "$HOME/.local/state/opencode" "$HOME/.local/state/opencode" \
  	--bind "$HOME/.cache/opencode" "$HOME/.cache/opencode" \
  	--bind "$HOME/.claude" "$HOME/.claude" \
  	--bind "$HOME/.claude.json" "$HOME/.claude.json" \
  	"${ro[@]}" \
  	-- /run/current-system/sw/bin/opencode "${mode[@]}" "$@"
  }
  alias opencode="echo Run opencode in a sandbox using ocode. && false"
fi

# Dot expansion
# i.e. cd ... goes ../../, etc.
function cd() {
    case "$1" in
        ...)    builtin cd ../..     ;;
        ....)   builtin cd ../../..  ;;
        .....)  builtin cd ../../../.. ;;
        *)      builtin cd "$@"      ;;
    esac
}

shopt -s cdspell 
shopt -s cmdhist histappend
shopt -s checkwinsize no_empty_cmd_completion
if [[ $BASH_VERSINFO -ge 4 ]]; then
  shopt -s checkjobs dirspell direxpand
fi


if (command -v fzf > /dev/null 2>&1); then
  eval "$(fzf --bash)"
fi

################
# PROMPT STUFF #
################
_get_host_alias() {
  case "$1" in
    Thomas-PowerBook-G3.local) printf '%s' "mbp" ;;
    ThomasPerBookG3)            printf '%s' "mbp" ;;
    *)                          printf '%s' "$1"  ;;
  esac
}

__get_host() {
  local h="${HOSTNAME:-$(hostname)}"

  # Try alias on full hostname first
  local alias
  alias=$(_get_host_alias "$h")
  if [[ "$alias" != "$h" ]]; then
    printf '%s' "$alias"
    return
  fi
  
  # Keep only the first two dot-separated parts
  local IFS='.'
  local parts=($h)
  if (( ${#parts[@]} >= 2 )); then
    printf '%s' "${parts[0]}.${parts[1]}"
  else
    printf '%s' "$h"
  fi
}

# thanks https://gist.github.com/Ragnoroct/c4c3bf37913afb9469d8fc8cffea5b2f
__get_git_branch() {
  local headfile head branch
  local dir="$PWD"

  while [ -n "$dir" ]; do
    if [ -e "$dir/.git/HEAD" ]; then
      headfile="$dir/.git/HEAD"
      break
    fi
    dir="${dir%/*}"
  done


  if [ -e "$headfile" ]; then
    read -r head < "$headfile" || return
    case "$head" in
      ref:*) branch="${head##*/}" ;;
      "") branch="";;
      *) branch="${head:0:7}" ;; # Detached head

    esac
  fi

  if [ -z "$branch" ]; then
    return 0
  fi

  echo "$branch"
}

__get_git_info() {
  local branch
  branch=$(__get_git_branch)
  if [ -z "$branch" ]; then
    return 0
  fi
  
  local git_status
  local color=$C_GREEN
  local porcelain
  porcelain=$(git status --porcelain 2>/dev/null)

  if [[ -n "$porcelain" ]]; then
    if grep -q '^??' <<< "$porcelain"; then
      git_status="*!"
      color=$C_RED
    else
      git_status="*"
      color=$C_YELLOW
    fi
  fi

  printf '%s' "[${C_BOLD}${color}${branch}${git_status}${C_RESET}]"
}

__short_pwd() {
    local pwd_str="$PWD"
    if [[ "$pwd_str" == "$HOME" ]]; then
        echo "~"
        return
    elif [[ "$pwd_str" == "$HOME/"* ]]; then
        pwd_str="~${pwd_str#$HOME}"
    fi

    local IFS='/'
    read -ra parts <<< "$pwd_str"
    local result=""

    for (( i = 0; i < ${#parts[@]} - 1; i++ )); do
        local part="${parts[$i]}"
        if [[ -n "$part" ]]; then
            if [[ -z "$result" && "$part" == "~" ]]; then
                result="~"  # Don't prepend /
            else
                result+="/${part:0:1}"
            fi
        fi
    done

    result+="/${parts[-1]}"
    echo "${result:-/}"
}

__set_prompt() {
  local p_exit p_host p_dir p_git p_symbol p_venv
  local code=${1:-$?}

  if (( code == 130 || code == 2 )); then
    p_exit="${C_YELLOW}${code}${C_RESET} "
  elif (( code != 0 )); then
    p_exit="${C_RED}${code}${C_RESET} "
  fi

  if [[ -n "${VIRTUAL_ENV:-}" ]]; then
    p_venv="[${C_CYAN}$(basename "$VIRTUAL_ENV")${C_RESET}]${C_RESET}"
  fi

  if [[ -n "$IN_NIX_SHELL" ]]; then
    p_nix_shell="[${C_MAGENTA}nix:$IN_NIX_SHELL${C_RESET}]${C_RESET}"
  fi

  # user@host:path, similar to rsync/scp formatting
  p_user="$(whoami)"
  p_host="$(__get_host)"
  p_dir="\w"
  p_join="[${C_BOLD}${p_user}@${p_host}:${p_dir}${C_RESET}]"

  p_git=$(__get_git_info)${C_RESET}
  p_pid="[${C_BOLD}$$${C_RESET}]"

  # genius ; prompt by @fanf https://lobste.rs/c/k5goph
  # so you can copy paste commands in triple clicks; the ":" is a no-op, so
  # the exit code is not executed with your code (until a new statement,
  # semicolon terminates the no-op)
  p_symbol=": ${p_exit};${C_RESET}"

  PS1="${p_venv}${p_nix_shell}${p_pid}${p_git}${p_join}\n${p_symbol} "
}

PROMPT_COMMAND='__set_prompt "$?"'

