# Jenkins Setup - Containerized Observability Stack

This guide covers setting up Prometheus and Grafana for monitoring the CI/CD pipeline and infrastructure.

## Quick Start

### Prerequisites

- Docker and Docker Compose installed
- Jenkins running and accessible
- SonarQube running and accessible

### 1. Configure Environment Variables

Create a `.env` file in the `observability/` directory:

```bash
cd observability
cat > .env <<EOF
GRAFANA_PASSWORD=your-strong-password
JENKINS_URL=http://jenkins-controller:8080
JENKINS_USER=admin
JENKINS_PASSWORD=your-jenkins-token
EOF
```

### 2. Start the Stack

```bash
cd observability
docker-compose up -d
```

Verify services are running:

```bash
docker-compose ps
```

Expected output:
- prometheus: Up
- grafana: Up
- node-exporter: Up
- jenkins-exporter: Up

### 3. Access Services

- **Prometheus:** http://localhost:9090
- **Grafana:** http://localhost:3000 (admin/your-password)
- **Node Exporter:** http://localhost:9100/metrics
- **Jenkins Exporter:** http://localhost:9107/metrics

## Prometheus Configuration

### Scrape Targets

Prometheus scrapes metrics from:

1. **Prometheus itself** - Internal metrics
2. **Node Exporter** - System metrics (CPU, Memory, Disk, Network)
3. **Jenkins** - Build metrics (builds, queue depth, executor usage)
4. **SonarQube** - Code quality metrics

### Query Examples

```promql
# Jenkins build rate (builds per minute)
rate(jenkins_builds_total[1m])

# Build success rate
rate(jenkins_builds_success_total[5m]) / rate(jenkins_builds_total[5m])

# System memory usage
100 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes * 100)

# CPU usage
100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)

# Disk usage
100 - (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"} * 100)
```

## Grafana Dashboards

### Import Dashboard

1. Access Grafana at http://localhost:3000
2. Go to **Dashboards > Import**
3. Upload JSON from `dashboards/` folder or paste JSON

### Built-in Dashboards

- **Node Exporter Full** - System metrics
- **Jenkins Build Metrics** - Pipeline statistics
- **SonarQube Metrics** - Code quality trends

### Create Custom Dashboard

1. **Dashboards > New Dashboard**
2. **Add Panel**
3. Configure query:
   - Data source: Prometheus
   - Metric: Select from dropdown
   - Visualize: Graph, Gauge, Stat, etc.

Example panels:

```
Panel: Jenkins Success Rate
Query: rate(jenkins_builds_success_total[5m]) / rate(jenkins_builds_total[5m]) * 100
Visualization: Gauge
Units: Percent (0-100)
Min: 0, Max: 100
Thresholds: Green >90%, Yellow >70%, Red <70%
```

## Alerting

### Configure Alerts (Optional)

1. Edit `observability/alerts.yml`:

```yaml
groups:
  - name: jenkins_alerts
    rules:
      - alert: HighBuildFailureRate
        expr: rate(jenkins_builds_failed_total[5m]) / rate(jenkins_builds_total[5m]) > 0.5
        for: 5m
        annotations:
          summary: "High build failure rate detected"
          description: "Build failure rate is {{ $value | humanizePercentage }}"

      - alert: SystemMemoryHigh
        expr: (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) > 0.9
        for: 5m
        annotations:
          summary: "High memory usage on {{ $labels.instance }}"
```

2. Configure Alertmanager (optional - beyond scope of this assignment)

## Troubleshooting

### Prometheus Not Scraping Metrics

```bash
# Check Prometheus targets
curl http://localhost:9090/api/v1/targets

# View scrape logs
docker logs prometheus | grep -i error

# Test connectivity to target
docker exec prometheus curl -v http://jenkins:8080/api/json
```

### Grafana Not Connecting to Prometheus

```bash
# Check data source configuration
# Grafana > Configuration > Data Sources > Prometheus

# Verify URL is correct:
# http://prometheus:9090 (internal Docker network)
# NOT http://localhost:9090
```

### Metrics Not Appearing

1. **Wait for scrape interval:**
   - Default is 15 seconds
   - Prometheus may take 1-2 minutes to collect first metrics

2. **Check metric names:**
   ```bash
   docker exec prometheus curl -s 'http://localhost:9090/api/v1/series' | jq .
   ```

3. **Verify exporter is running:**
   ```bash
   docker logs node-exporter
   docker logs jenkins-exporter
   ```

## Maintenance

### Backup Prometheus Data

```bash
# Prometheus stores data in Docker volume
docker cp prometheus:/prometheus/wal prometheus-backup
tar -czf prometheus-backup.tar.gz prometheus-backup/
```

### Update Images

```bash
cd observability
docker-compose pull
docker-compose up -d
```

### Clean Up

```bash
# Stop all services
docker-compose down

# Remove volumes (WARNING: deletes all data)
docker-compose down -v

# Remove all images
docker-compose down -v --rmi all
```

## Next Steps

1. ✓ Prometheus and Grafana running
2. ✓ Metrics being collected
3. → Create custom dashboards for your pipeline
4. → Set up alerts for critical metrics
5. → Configure long-term metrics storage (optional)

## Documentation

- [Prometheus Official Docs](https://prometheus.io/docs/)
- [Grafana Official Docs](https://grafana.com/docs/)
- [Node Exporter Metrics](https://github.com/prometheus/node_exporter)
- [Jenkins Prometheus Metrics](https://plugins.jenkins.io/prometheus/)
