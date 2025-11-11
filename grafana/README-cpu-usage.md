# CPU Usage dashboard (demo)

This folder contains a Grafana dashboard JSON for the demo metric `cpu_usage` and instructions to run it locally with the demo stack in this repository.

Files added

- `grafana/dashboards/definitions/cpu_usage.json` - Grafana dashboard that visualizes `cpu_usage` from the provisioned Prometheus datasource.

What the dashboard shows

- "CPU Usage by instance" (time series) — uses a Prometheus expression based on `node_cpu_seconds_total` to show CPU busy percentage per instance.
- "Overall average CPU Usage" (stat) — average CPU usage across instances.
- "Max CPU by instance (recent)" (table) — recent per-instance maxima.
- Additional panels show running processes, context switches/sec, average frequency and CPU core counts. All panels query the provisioned Prometheus datasource (`DS_PROMETHEUS_UID`).

- Time series: `avg by (instance) (cpu_usage)` - CPU usage trends per instance.
- Stat: `avg(cpu_usage)` - overall average CPU usage.
- Table: `max by (instance) (cpu_usage)` - recent maxima per instance.
- Gauge: `avg by (instance) (avg_over_time(cpu_freq_hz_avg[5m])) / 1e9`  - average frequency

How it is loaded automatically

This repository provisions dashboards from the files under `/etc/grafana/provisioning/dashboards/definitions` inside the Grafana container (see `grafana/dashboards/dashboard.yaml`). The included `cpu_usage.json` is placed in `grafana/dashboards/definitions/` so Grafana will pick it up on startup when the demo stack is started using the repository's `docker-compose.yaml`.

Run the demo stack (local)

1. Start the stack from the repository root:

```bash
docker-compose up -d
```

2. Wait for Grafana to start (logs show readiness). Grafana will be available at http://localhost:3000 by default. The default credentials for the official Grafana image are `admin` / `admin` unless changed by your environment.

3. Open Grafana and the dashboard:

- If provisioning worked, the dashboard will appear under "TestFolder" (the `folder` configured in `grafana/dashboards/dashboard.yaml`) with the title `CPU Usage (demo)`.


You can run or adapt that script to generate `cpu_usage` metrics. The dashboard queries Prometheus via the provisioned datasource with UID `DS_PROMETHEUS_UID` (see `grafana/datasources/datasource.yaml`).


Where the metrics come from

- Prometheus (service `prometheus`) scrapes the included `node-exporter` service (job `node-exporter`) defined in `prometheus/prometheus.yml`. The node exporter exposes `node_cpu_seconds_total`, `node_procs_running`, `node_context_switches_total`, etc., which the dashboard queries. Pushgateway (service `pushgateway`) accepts pushed metrics from short-lived jobs or helpers. This repository includes `scripts/push_cpu_freq.sh` and a lightweight compose helper service `cpu-freq-pusher` (see `docker-compose.yaml`) that runs the script periodically and pushes an averaged CPU frequency metric named `cpu_freq_hz_avg` to the Pushgateway. Prometheus scrapes the Pushgateway (job `pushgateway`), so pushed metrics are ingested into Prometheus and become available to Grafana.


Run the demo stack (locally)

1. Start the stack from the repository root:

```bash
docker-compose up -d
```

2. Services started by the compose file that are relevant to the dashboard:

- Grafana: http://localhost:3000 (container `grafana`)
- Prometheus: http://localhost:9090 (container `prometheus`)
- node-exporter: http://localhost:9100 (container `node-exporter`)
- pushgateway: http://localhost:9091 (container `pushgateway`)
