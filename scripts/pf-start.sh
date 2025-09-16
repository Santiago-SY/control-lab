#!/usr/bin/env bash
#!/usr/bin/env bash
set -euo pipefail

start_pf () {
  # args: name ns svc local_port remote_port
  local name="$1"
  local ns="$2"
  local svc="$3"
  local lport="$4"
  local rport="$5"

  local pid="/tmp/${name}.pid"
  local log="/tmp/${name}.log"

  if [[ -f "$pid" ]] && kill -0 "$(cat "$pid")" 2>/dev/null; then
    echo ">> $name ya estaba corriendo (PID $(cat "$pid"))."
    return
  fi

  echo ">> Iniciando $name (kubectl -n $ns port-forward svc/$svc $lport:$rport)…"
  nohup kubectl -n "$ns" port-forward "svc/$svc" "$lport:$rport" >"$log" 2>&1 &
  echo $! > "$pid"
  sleep 1
  echo " -> PID $(cat "$pid"). Log: $log"
}

# Forwards que usamos
start_pf grafana-pf       monitoring kube-prometheus-stack-grafana       3000 80
start_pf alertmanager-pf  monitoring kube-prometheus-stack-alertmanager  9093 9093
# start_pf prometheus-pf    monitoring kube-prometheus-stack-prometheus    9090 9090  # opcional

echo "Grafana:       http://localhost:3000"
echo "Alertmanager:  http://localhost:9093"
# echo "Prometheus:    http://localhost:9090"
