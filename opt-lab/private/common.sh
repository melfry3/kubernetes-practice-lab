# shared helpers (sourced by lab-root)
pass() { echo "  [PASS] $*"; }
fail() { echo "  [FAIL] $*"; FAILED=1; }

do_reset() {
  local home="$1"
  rm -f $STATE/current
  for ns in $(kubectl get ns -o jsonpath='{.items[*].metadata.name}' 2>/dev/null); do
    case "$ns" in default|kube-system|kube-public|kube-node-lease) ;; *) kubectl delete ns "$ns" --wait=false >/dev/null 2>&1 ;; esac
  done
  kubectl -n default delete deploy,rs,sts,ds,job,cronjob,svc,cm,secret,ingress,pvc --all --ignore-not-found --wait=false >/dev/null 2>&1
  kubectl -n default delete pod --all --grace-period=0 --force --ignore-not-found >/dev/null 2>&1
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
  rm -rf "$home/app"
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
