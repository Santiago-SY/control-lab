#!/usr/bin/env bash
set -euo pipefail

stop_pf () {
  local name="${1:-}"
  local pid="/tmp/${name}.pid"

  if [[ -z "$name" ]]; then
    echo ">> Falta el nombre"; return 1
  fi

  if [[ -f "$pid" ]]; then
    echo ">> Matando $name (PID $(cat "$pid"))…"
    kill "$(cat "$pid")" 2>/dev/null || true
    rm -f "$pid"
  else
    echo ">> $name: no hay PID en $pid (¿ya estaba parado?)"
  fi
}

stop_pf "grafana-pf"
stop_pf "alertmanager-pf"
# stop_pf "prometheus-pf"   # descomentá si lo usás

echo "Port-forwards detenidos."
