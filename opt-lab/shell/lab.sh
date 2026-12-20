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
