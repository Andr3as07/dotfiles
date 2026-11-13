#     _              _     _____            ___ ______
#    / \   _ __   __| |_ _|___ /  __ _ ___ / _ \  ___/
#   / _ \ | '_ \ / _` | '__||_ \ / _` / __/ | | \ \   
#  / ___ \| | | | (_| | |  ___) | (_| \__ \ |_| |\ \  
# /_/   \_|_| |_|\__,_|_| |____/ \__,_|___/\___/  \_\ 
# https://github.com/Andr3as07
#
# Bash configuration file

export CLICOLOR=1
export TERM=xterm-256color

source ~/.config/bash/bash-preexec.sh

# Prompt
eval "$(starship init bash)"

# Alias
source $XDG_CONFIG_HOME/sh/alias

# alias-finder: list aliases that could replace the start of a command, best match first
alias-finder() {
  local cmd="$*" name value
  for name in "${!BASH_ALIASES[@]}"; do
    value=${BASH_ALIASES[$name]%" "}
    [[ ${#value} -gt ${#name} && ( $cmd == "$value" || $cmd == "$value "* ) ]] &&
      printf "%s\t%s='%s'\n" "${#value}" "$name" "$value"
  done | sort -rn | cut -f2-
}
# Hint the best alias before running a typed command
_alias_finder_hint() {
  local hit
  hit=$(alias-finder "$1" | head -1)
  [ -n "$hit" ] && printf '\e[2malias: %s\e[0m\n' "$hit"
  return 0
}
preexec_functions+=(_alias_finder_hint)

# genpass-apple / genpass-monkey / genpass-xkcd: password generators with at
# least 128 bits each, modeled on the oh-my-zsh genpass plugin. Optional NUM
# prints that many. Uses $SRANDOM (bash 5.1+, backed by getrandom).
if [ -n "$SRANDOM" ]; then
  # REPLY = uniform random integer in [0, $1); rejection sampling avoids modulo bias
  _genpass_rand() {
    local lim=$(( 4294967296 / $1 * $1 ))
    REPLY=$SRANDOM
    while (( REPLY >= lim )); do REPLY=$SRANDOM; done
    REPLY=$(( REPLY % $1 ))
  }
  _genpass_usage() {
    [[ $# -le 1 && ( -z $1 || $1 =~ ^[1-9][0-9]*$ ) ]] || { echo "usage: ${FUNCNAME[1]} [NUM]" >&2; return 1; }
  }

  # 6 pseudowords (cvccvc), one digit, one capital: xudmec-4ambyj-tavric-mumpub-mydVop-bypjyp
  genpass-apple() {
    _genpass_usage "$@" || return
    local cons=bcdfghjklmnpqrstvwxz vow=aeiouy s up pos i j k
    for (( i = 0; i < ${1:-1}; i++ )); do
      s=
      for (( j = 0; j < 6; j++ )); do
        (( j )) && s+=-
        for k in c v c c v c; do
          if [[ $k == c ]]; then _genpass_rand 20; s+=${cons:REPLY:1}
          else _genpass_rand 6; s+=${vow:REPLY:1}; fi
        done
      done
      # digit replaces the first or last letter of a random word
      _genpass_rand 6; pos=$(( REPLY * 7 )); _genpass_rand 2; pos=$(( pos + REPLY * 5 ))
      _genpass_rand 10; s=${s:0:pos}$REPLY${s:pos+1}
      # capitalize one random letter
      while _genpass_rand ${#s}; [[ ${s:REPLY:1} != [a-z] ]]; do :; done
      up=${s:REPLY:1}; s=${s:0:REPLY}${up^^}${s:REPLY+1}
      echo "$s"
    done
  }

  # 26 chars of lowercase Crockford base32 (130 bits): nz5ej2kypkvcw0rn5cvhs6qxtm
  genpass-monkey() {
    _genpass_usage "$@" || return
    local chars=abcdefghjkmnpqrstvwxyz0123456789 s i j
    for (( i = 0; i < ${1:-1}; i++ )); do
      s=
      for (( j = 0; j < 26; j++ )); do _genpass_rand 32; s+=${chars:REPLY:1}; done
      echo "$s"
    done
  }

  # Word count, then dictionary words of 1-6 letters: 9-mien-flood-Patti-buxom-dozes-ickier-pay-ailed-Foster
  genpass-xkcd() {
    _genpass_usage "$@" || return
    local dict=/usr/share/dict/words words n s i j
    [[ -r $dict ]] || { echo "genpass-xkcd: file not found: $dict" >&2; return 1; }
    mapfile -t words < <(LC_ALL=C grep -E '^[a-zA-Z]{1,6}$' "$dict")
    (( ${#words[@]} >= 2 )) || { echo "genpass-xkcd: not enough suitable words" >&2; return 1; }
    # enough words for 128 bits: ceil(128 / log2(N))
    n=$(awk -v N=${#words[@]} 'BEGIN { x = 128 * log(2) / log(N); n = int(x); print (n < x) ? n + 1 : n }')
    for (( i = 0; i < ${1:-1}; i++ )); do
      s=$n
      for (( j = 0; j < n; j++ )); do _genpass_rand ${#words[@]}; s+=-${words[REPLY]}; done
      echo "$s"
    done
  }
fi

# Colors
# source $XDG_CONFIG_HOME/sh/color

# Options
HISTCONTROL=ignoredups
HISTSIZE=20000
HISTFILESIZE=20000
shopt -s histappend

shopt -s autocd
shopt -s cdspell
shopt -s dirspell
shopt -s direxpand
shopt -s histreedit
shopt -s histverify

shopt -u cdable_vars

# Display colorscript
#colorscript.sh -r

eval "$(atuin init bash)"

eval "$(thefuck --alias)"
# FIXME: This has some problems if we connect with ssh
# bind "\"\C-f\": \"fuck\""

# Private, untracked overrides
[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/sh/.sh-private" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/sh/.sh-private"
[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/bash/.bashrc-private" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/bash/.bashrc-private"

# zoxide must be initialized last (its doctor warns otherwise)
export _ZO_DOCTOR=0
eval "$(zoxide init --cmd cd bash)"

# Every terminal joins the global "main" tmux session (detach to get a plain shell)
if [[ $- == *i* && -t 1 && -z $TMUX && -z $SSH_CONNECTION && $TERM_PROGRAM != vscode ]] && command -v tmux >/dev/null; then
  tmux new-session -A -s main
fi
