#!/usr/bin/env bash
set -euo pipefail

echo ">> Escalando runner a 0…"
kubectl -n control-lab scale deploy/control-lab-runner --replicas=0 || true

"$(dirname "$0")/pf-stop.sh" || true
echo "OK."
