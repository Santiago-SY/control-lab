#!/usr/bin/env bash
set -euo pipefail

echo ">> Aplicando namespace y recursos del runner…"
kubectl apply -f k8s/00-namespace.yaml
kubectl -n control-lab apply -f k8s/10-configmap-targets.yaml
kubectl -n control-lab apply -f k8s/20-deployment.yaml
kubectl -n control-lab apply -f k8s/30-service.yaml
kubectl -n control-lab apply -f k8s/40-servicemonitor.yaml

echo ">> Reglas de Prometheus (SLO/latencias)…"
kubectl -n monitoring apply -f k8s/60-prometheusrule-slo.yaml

echo ">> Esperando rollout del runner…"
kubectl -n control-lab rollout status deploy/control-lab-runner

echo "OK."
