# Control Lab — SLO / Uptime (K8s + Prometheus + Grafana)

> Homelab minimalista para medir disponibilidad y latencia de endpoints (targets) con **Prometheus** y visualizar **SLOs** en **Grafana**. Incluye **Alertmanager** y reglas de alertas listas.

---

##  Stack
- **Kubernetes** (kind/microk8s/minikube o el que tengas)
- **Prometheus Operator** (kube-prometheus-stack)
- **Prometheus / Alertmanager**
- **Grafana**
- **Runner** (pod Python que realiza requests a tus URLs y expone métricas)
- **Terraform** (solo para bootstrap / opcional según tu entorno)

---

##  ¿Qué hace este lab?
1. Despliega un **runner** que consulta endpoints definidos en un `ConfigMap` y expone métricas en `/metrics`.
2. Prometheus **scrapea** esas métricas.
3. Se generan **recording rules** (SLOs, percentiles p95/p99 de latencia, etc.) y **alertas**.
4. Grafana muestra todo en el panel *“Control Lab — SLO_Uptime (v2)”* (incluido en este repo).

---

##  Estructura
```
.
├── grafana/
│   └── dashboards/
│       └── Control Lab — SLO_Uptime (v2).json
├── infra/               # (opcional) terraform/helm helpers
├── k8s/                 # manifiestos K8s
│   ├── 00-namespace.yaml
│   ├── 10-configmap-targets.yaml     # targets (endpoints) del runner
│   ├── 20-deployment.yaml            # runner
│   ├── 30-service.yaml               # metrics svc del runner
│   ├── 40-servicemonitor.yaml        # ServiceMonitor para Prometheus
│   └── 60-prometheusrule-slo.yaml    # recording rules + alertas
├── runner/              # código del runner (python)
│   ├── app.py
│   ├── Dockerfile
│   └── requirements.txt
└── scripts/             # helpers locales
    ├── up.sh            # aplica/actualiza todo en K8s
    ├── down.sh          # borra recursos del lab
    ├── pf-start.sh      # abre port-forwards a Grafana/Alertmanager
    └── pf-stop.sh       # cierra port-forwards
```

---

##  Quick start

> Requisitos: `kubectl` conectado a tu cluster, Prometheus Operator instalado (o usa los charts que prefieras).

1) **Aplicar/actualizar recursos del lab**
```bash
./scripts/up.sh
```

2) **Abrir UIs (port-forward en background)**
```bash
./scripts/pf-start.sh
# Grafana       -> http://localhost:3000  (dashboard importado abajo)
# Alertmanager  -> http://localhost:9093
```

> **Credenciales Grafana (por defecto):** `admin / admin` (cambialas luego).

3) **Bajar todo temporalmente**
```bash
./scripts/pf-stop.sh   # cierra port-forwards
./scripts/down.sh      # elimina recursos del lab
```

---

##  Configurar tus targets (URLs)
Editá `k8s/10-configmap-targets.yaml`:

```yaml
data:
  targets.yaml: |
    targets:
      - name: google
        url: https://www.google.com
      - name: p1doks
        url: https://p1doks.com
      - name: httpstat500
        url: https://httpstat.us/500
      - name: slow2s
        url: https://httpstat.us/200?sleep=2000
```

Aplicá cambios con `./scripts/up.sh`.

---

##  Métricas & SLOs

El runner expone (entre otras) métricas base que las recording rules transforman a indicadores:

- **Availability / Éxito:** `synthetic_availability`  
  - Recording rules:  
    - `synthetic:availability:ratio_5m` (promedio 5m)  
    - `synthetic:availability:ratio_30m` (promedio 30m)  
  - **SLO target:** variable `$slo` (por defecto `0.95` → 95%)

- **Latencia (histograma):** `synthetic_latency_seconds_bucket`  
  - Recording rules:  
    - `synthetic:latency:p95_5m_seconds`  
    - `synthetic:latency:p99_5m_seconds`

- **Error rate:** `1 - synthetic:availability:ratio_*`

### Error Budget & Burn-rate
- **Error Budget** = `1 - SLO`. Para SLO=95%, budget=5% de fallos permitido en la ventana.
- **Burn‑rate** ≈ qué rápido consumimos el budget medido en una ventana corta vs. larga.  
  Regla típica: `burn_5m > 14.4 × burn_2h` (alerta crítica: quema muy rápida).

Todo esto ya está definido en `k8s/60-prometheusrule-slo.yaml` (podés adaptar umbrales fácilmente).

---

##  Dashboard Grafana

El JSON del tablero está en:
```
grafana/dashboards/Control Lab — SLO_Uptime (v2).json
```
Importalo en Grafana (Dashboards → Import) o automatizalo como prefieras.

### Filtros del tablero
- **Targets:** lista de endpoints configurados en el `ConfigMap`.
- **SLO target (0‑1):** por defecto `0.95` (95%).

---

##  Alertas

Reglas incluidas (ejemplos):
- `SLOAvailabilityBelowTargetShort` (5m por debajo de SLO – **critical**)
- `SLOAvailabilityBelowTargetLong`  (30m por debajo de SLO – **warning**)
- `HighLatencyP95` (p95 > 500ms, 10m – **warning**)
- `HighLatencyP99` (p99 > 800ms, 5m – **critical**)

Verifica que estén cargadas:
```bash
kubectl -n monitoring get prometheusrule control-lab-slo -o yaml | head
```

Abrí **Alertmanager**:
```bash
# si no usaste pf-start.sh
kubectl -n monitoring port-forward svc/kube-prometheus-stack-alertmanager 9093:9093
# http://localhost:9093
```

---

##  Credenciales por defecto
- **Grafana:** `admin / admin`  
> Cambialas luego en *Configuration → Users → Admin* o usa provisioning seguro.

---

##  Limpieza
```bash
./scripts/pf-stop.sh
./scripts/down.sh
```

---

##  Notas
- Si tu cluster no tiene Prometheus Operator, podés adaptar los manifiestos para tu setup (prometheus “clásico” + scrape config del runner).
- Los scripts de port-forward corren en background y guardan PIDs en `/tmp/*.pid`.

---

##  Licencia
MIT — Usá y adaptá este lab libremente. ¡PRs y sugerencias bienvenidos!
