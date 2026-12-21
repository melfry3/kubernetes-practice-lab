# Sourced by the practice user's shell. /opt/lab/bin/lab is a child process, so
# it cannot change the current directory of the shell that invoked it.
lab() {
  local _lab_cmd="${1-}"
  local _lab_status
  /opt/lab/bin/lab "$@"
  _lab_status=$?
  case "$_lab_cmd" in
    start|next|reset)
      cd ~ || :
      ;;
  esac
  return "$_lab_status"
}

# Show the current scenario number in the prompt and the terminal title, e.g.
#   candidate@k8s-lab:~ [lab 18]$
# The number is read from /var/lib/lab/current (world-readable) before every
# prompt, so it follows lab start, lab next and lab reset without a new login.
# With no scenario running the prompt looks exactly as it did before.
__lab_prompt_refresh() {
  local _n="" _rest=""
  __lab_tag=""
  if [ -r /var/lib/lab/current ]; then
    IFS=' ' read -r _n _rest < /var/lib/lab/current || :
  fi
  case "$_n" in
    ''|*[!0-9]*) ;;
    *) printf -v __lab_tag ' [lab %d]' "$((10#$_n))" ;;
  esac
}
__lab_prompt_install() {
  case "$-" in *i*) ;; *) return 0 ;; esac
  [ -n "${PS1-}" ] || return 0
  case "$PS1" in *'$__lab_tag'*) return 0 ;; esac
  local _mark='\a\]'
  PS1="${PS1/"$_mark"/\$__lab_tag$_mark}"
  _mark='\$ '
  if [ "${PS1%"$_mark"}" != "$PS1" ]; then
    PS1="${PS1%"$_mark"}\$__lab_tag$_mark"
  else
    PS1="$PS1"'$__lab_tag'
  fi
  case ";${PROMPT_COMMAND[*]-};" in
    *';__lab_prompt_refresh;'*) ;;
    *)
      if [ -z "${PROMPT_COMMAND+x}" ]; then
        PROMPT_COMMAND=__lab_prompt_refresh
      elif [[ "$(declare -p PROMPT_COMMAND 2>/dev/null)" == "declare -a"* ]]; then
        PROMPT_COMMAND+=(__lab_prompt_refresh)
      else
        PROMPT_COMMAND="$PROMPT_COMMAND"';__lab_prompt_refresh'
      fi
      ;;
  esac
}
__lab_prompt_install
