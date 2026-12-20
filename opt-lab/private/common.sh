# shared helpers (sourced by lab-root)
pass() { echo "  [PASS] $*"; }
fail() { echo "  [FAIL] $*"; FAILED=1; }

restore_home_caches() { # home user
  local home="$1" u="$2" p
  [ -n "$home" ] && [ -n "$u" ] && [ "$u" != root ] || return 0
  # Setup runs as root with HOME set to the practice home. npm and similar
  # tools can leave root-owned cache files that later break candidate commands.
  for p in "$home/.npm" "$home/.cache" "$home/.npmrc"; do
    [ -e "$p" ] || continue
    chown -R "$u:$u" "$p"
  done
}

start_bg_as_user() { # user cmd...  -> prints the real child pid
  local u="$1"; shift
  sudo -u "$u" bash -c '
    "$@" >/dev/null 2>&1 &
    echo $!
  ' bash "$@"
}

lab_cleanup_host() { # home user
  local home="$1" u="$2"
  # leftover processes started by Linux scenarios
  pkill -f '/var/lib/lab-extra/' >/dev/null 2>&1 || true
  pkill -f 'lab-hog' >/dev/null 2>&1 || true
  pkill -x lab-hog >/dev/null 2>&1 || true
  pkill -f 'lab-port-blocker' >/dev/null 2>&1 || true
  if [ -n "$home" ]; then
    pkill -f "$home/app/" >/dev/null 2>&1 || true
    # lab 9 leaves "sleep 3600" whose argv does not include the app path
    if [ -f "$home/app/run.pid" ]; then
      pid=$(cat "$home/app/run.pid" 2>/dev/null || true)
      [ -n "$pid" ] && kill "$pid" >/dev/null 2>&1 || true
    fi
    # npm/node/sleep started from ~/app often have argv without the app path.
    # Kill those leftovers only. Do not kill the learner's shell or `lab` itself
    # when the current directory is ~/app.
    local pid cwd comm
    for pid in /proc/[0-9]*; do
      pid=${pid#/proc/}
      cwd=$(readlink "/proc/$pid/cwd" 2>/dev/null || true)
      case "$cwd" in
        "$home/app"|"$home/app"/*) ;;
        *) continue ;;
      esac
      comm=$(cat "/proc/$pid/comm" 2>/dev/null || true)
      case "$comm" in
        node|npm|sleep|lab-hog)
          kill "$pid" >/dev/null 2>&1 || true
          ;;
      esac
    done
  fi
  # node servers left listening by Linux/Docker host scenarios
  for port in 3000 8080; do
    fuser -k ${port}/tcp >/dev/null 2>&1 || true
  done
  if [ -d /var/lib/lab-extra ]; then
    for pf in /var/lib/lab-extra/*.pid; do
      [ -f "$pf" ] || continue
      pid=$(cat "$pf" 2>/dev/null || true)
      [ -n "$pid" ] && kill "$pid" >/dev/null 2>&1 || true
    done
  fi
  # systemd unit planted by the services scenario
  if command -v systemctl >/dev/null 2>&1; then
    systemctl stop lab-notes.service >/dev/null 2>&1 || true
    systemctl disable lab-notes.service >/dev/null 2>&1 || true
    rm -f /etc/systemd/system/lab-notes.service
    systemctl daemon-reload >/dev/null 2>&1 || true
  fi
  rm -rf /var/lib/lab-extra /opt/lab-extra
  # package the install-packages scenario asks for
  if [ -f $STATE/installed-tree ]; then
    DEBIAN_FRONTEND=noninteractive apt-get remove -y -qq tree >/dev/null 2>&1 || true
    rm -f $STATE/installed-tree
  fi
  # PATH edits the candidate may have added for the PATH scenario
  if [ -n "$home" ] && [ -d "$home" ]; then
    for f in "$home/.bashrc" "$home/.profile" "$home/.bash_profile"; do
      [ -f "$f" ] || continue
      sed -i '/# BEGIN lab-scenario-path/,/# END lab-scenario-path/d' "$f" 2>/dev/null || true
      sed -i '\|lab-extra/bin|d' "$f" 2>/dev/null || true
    done
    rm -rf "$home/lab-tools"
  fi
}

do_reset() {
  local home="$1"
  rm -f $STATE/current
  for ns in $(kubectl get ns -o jsonpath='{.items[*].metadata.name}' 2>/dev/null); do
    case "$ns" in default|kube-system|kube-public|kube-node-lease) ;; *) kubectl delete ns "$ns" --wait=false >/dev/null 2>&1 ;; esac
  done
  kubectl -n default delete deploy,rs,sts,ds,job,cronjob,svc,cm,secret,ingress,pvc,networkpolicy,role,rolebinding,sa,hpa --all --ignore-not-found --wait=false >/dev/null 2>&1
  kubectl -n default delete pod --all --grace-period=0 --force --ignore-not-found >/dev/null 2>&1
  kubectl delete pv --all --ignore-not-found --wait=false >/dev/null 2>&1
  # wait for non-system namespaces to go away (max ~90 s)
  for i in $(seq 1 45); do
    left=$(kubectl get ns --no-headers 2>/dev/null | awk '{print $1}' | grep -vE '^(default|kube-system|kube-public|kube-node-lease)$' | wc -l)
    [ "$left" = 0 ] && break; sleep 2
  done
  # images the candidate or a scenario built (keep k3s system images + node base image)
  for img in $(k3s ctr -n k8s.io images ls -q 2>/dev/null | grep -E '^(docker.io/library/|localhost/)' | grep -vE '^docker.io/library/node:'); do
    k3s ctr -n k8s.io images rm "$img" >/dev/null 2>&1
  done
  docker ps -aq | xargs -r docker rm -f >/dev/null 2>&1
  docker image ls --format '{{.Repository}}:{{.Tag}}' | grep -vE '^node:20-alpine$|<none>' | xargs -r docker rmi -f >/dev/null 2>&1
  docker image prune -f >/dev/null 2>&1
  lab_cleanup_host "$home" "$user"
  restore_home_caches "$home" "$user"
  # Keep the ~/app directory itself. Deleting it leaves a shell that was sitting
  # there with a missing cwd, which prints getcwd/shell-init errors.
  if [ -d "$home/app" ]; then
    find "$home/app" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
  else
    mkdir -p "$home/app"
  fi
  if [ -n "$user" ] && [ "$user" != root ]; then
    chown "$user:$user" "$home/app"
  fi
  # always give the user a working kubeconfig back
  if [ -n "$user" ] && [ "$user" != root ]; then
    install -d -m 700 -o "$user" -g "$user" "$home/.kube"
    install -m 600 -o "$user" -g "$user" /etc/rancher/k3s/k3s.yaml "$home/.kube/config"
  fi
}

# build an image with docker and import it into k3s containerd
build_import() { # dir image
  docker build -q -t "$2" "$1" >/dev/null || { echo "  (setup) docker build failed for $2"; return 1; }
  docker save "$2" | k3s ctr -n k8s.io images import - >/dev/null || { echo "  (setup) import failed for $2"; return 1; }
}

sel_of() { # ns deploy -> label selector string
  kubectl -n "$1" get deploy "$2" -o json 2>/dev/null | jq -r '.spec.selector.matchLabels | to_entries | map(.key+"="+.value) | join(",")'
}

check_deploy() { # ns deploy
  local ns=$1 d=$2
  if ! kubectl -n "$ns" get deploy "$d" >/dev/null 2>&1; then fail "Deployment '$d' not found in namespace '$ns'"; return; fi
  if ! kubectl -n "$ns" rollout status deploy/"$d" --timeout=45s >/dev/null 2>&1; then
    fail "Deployment $ns/$d is not fully rolled out and Ready (look at: kubectl -n $ns get pods)"; return; fi
  local sel; sel=$(sel_of "$ns" "$d")
  local pods; pods=$(kubectl -n "$ns" get pods -l "$sel" -o json | jq '[.items[] | select(.metadata.deletionTimestamp == null)]')
  local total ready restarts
  total=$(echo "$pods" | jq 'length')
  ready=$(echo "$pods" | jq '[.[] | select(any(.status.conditions[]?; .type=="Ready" and .status=="True"))] | length')
  restarts=$(echo "$pods" | jq '[.[] | .status.containerStatuses[]?.restartCount] | add // 0')
  if [ "$total" -lt 1 ] || [ "$ready" != "$total" ]; then fail "Pods for $d: $ready of $total Ready"; return; fi
  sleep 12
  local r2 ready2
  pods=$(kubectl -n "$ns" get pods -l "$sel" -o json | jq '[.items[] | select(.metadata.deletionTimestamp == null)]')
  r2=$(echo "$pods" | jq '[.[] | .status.containerStatuses[]?.restartCount] | add // 0')
  ready2=$(echo "$pods" | jq '[.[] | select(any(.status.conditions[]?; .type=="Ready" and .status=="True"))] | length')
  if [ "$ready2" != "$total" ]; then fail "Pods for $d stopped being Ready during the check (flapping?)"; return; fi
  if [ "$r2" != 0 ]; then fail "Pods for $d have restarted $r2 time(s). Healthy pods should show 0 restarts (if you fixed it in place: kubectl -n $ns rollout restart deploy/$d)"; return; fi
  pass "Deployment $ns/$d: $total/$total pods Ready, 0 restarts"
}

check_http() { # ns svc path expect
  local ns=$1 s=$2 p=$3 want=$4
  if ! kubectl -n "$ns" get svc "$s" >/dev/null 2>&1; then fail "Service '$s' not found in namespace '$ns'"; return; fi
  local ip port eps body
  ip=$(kubectl -n "$ns" get svc "$s" -o jsonpath='{.spec.clusterIP}')
  port=$(kubectl -n "$ns" get svc "$s" -o jsonpath='{.spec.ports[0].port}')
  eps=$(kubectl -n "$ns" get endpoints "$s" -o jsonpath='{.subsets[*].addresses[*].ip}' 2>/dev/null)
  [ -z "$eps" ] && { fail "Service $ns/$s has no endpoints (its selector matches no Ready pods)"; return; }
  body=$(curl -s -m 5 "http://$ip:$port$p")
  if echo "$body" | grep -q -- "$want"; then pass "curl http://$ip:$port$p (Service $ns/$s) returned: $(echo "$body" | head -c 160)"
  else fail "curl http://$ip:$port$p (Service $ns/$s) did not return the expected response. Got: '$(echo "$body" | head -c 160)'"; fi
}

check_http_local() { # url expect
  local url=$1 want=$2 body
  body=$(curl -s -m 5 "$url" || true)
  if echo "$body" | grep -q -- "$want"; then pass "curl $url returned: $(echo "$body" | head -c 160)"
  else fail "curl $url did not return the expected response. Got: '$(echo "$body" | head -c 160)'"; fi
}

check_image() { # name:tag
  if docker image inspect "$1" >/dev/null 2>&1; then pass "Docker image $1 exists"
  else fail "Docker image $1 not found (docker images)"; fi
}

# Round-robin helpers. State lives in $STATE/round-<category>
round_file() { echo "$STATE/round-$1"; }

scenario_pool() { # category -> padded ids, one per line
  local want="$1" d n cat
  for d in "$LAB"/scenarios/*/; do
    n=$(basename "$d")
    CATEGORY="Kubernetes"
    # shellcheck disable=SC1090
    . "$d/meta"
    cat=$(echo "${CATEGORY:-Kubernetes}" | tr 'A-Z' 'a-z')
    if [ "$want" = all ] || [ "$cat" = "$want" ]; then
      echo "$n"
    fi
  done
}

round_load_or_new() { # category
  local cat="$1" f pool
  f=$(round_file "$cat")
  pool=$(scenario_pool "$cat")
  if [ -z "$pool" ]; then
    echo "No scenarios in category $cat" >&2
    return 1
  fi
  if [ ! -f "$f" ]; then
    round_new "$cat"
    return
  fi
  # drop ids that no longer exist; keep remaining order
  ROUND=$(awk -F= '/^ROUND=/{print $2}' "$f")
  LEFT=$(awk -F= '/^LEFT=/{print $2}' "$f")
  DONE=$(awk -F= '/^DONE=/{print $2}' "$f")
  local kept="" id
  for id in $LEFT; do
    echo "$pool" | grep -qx "$id" && kept="$kept $id"
  done
  LEFT=$(echo "$kept" | xargs)
  if [ -z "$LEFT" ]; then
    round_new "$cat"
  else
    round_save "$cat"
  fi
}

round_new() { # category
  local cat="$1"
  ROUND=$(( ${ROUND:-0} + 1 ))
  LEFT=$(scenario_pool "$cat" | shuf | xargs)
  DONE=""
  round_save "$cat"
}

round_save() { # category
  local f
  f=$(round_file "$1")
  umask 022
  cat > "$f" <<EOF
ROUND=${ROUND:-1}
LEFT=${LEFT}
DONE=${DONE}
EOF
}
