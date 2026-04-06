#!/bin/bash
# User data script for Monitoring Server
# Installs Prometheus and Grafana

set -e

exec > >(tee /var/log/user-data.log)
exec 2>&1

APP_SERVER_IP="${app_server_ip}"

echo "==================================="
echo "Starting Monitoring Server Setup"
echo "==================================="

# Update system
apt-get update
apt-get upgrade -y

# Install dependencies
apt-get install -y wget curl apt-transport-https software-properties-common

# ============================================
# INSTALL PROMETHEUS
# ============================================

echo "Installing Prometheus..."
cd /tmp
wget https://github.com/prometheus/prometheus/releases/download/v2.48.0/prometheus-2.48.0.linux-amd64.tar.gz
tar xvfz prometheus-2.48.0.linux-amd64.tar.gz
mv prometheus-2.48.0.linux-amd64 /opt/prometheus
rm prometheus-2.48.0.linux-amd64.tar.gz

# Create Prometheus user
useradd --no-create-home --shell /bin/false prometheus

# Create directories
mkdir -p /etc/prometheus /var/lib/prometheus
chown prometheus:prometheus /var/lib/prometheus

# Copy binaries
cp /opt/prometheus/prometheus /usr/local/bin/
cp /opt/prometheus/promtool /usr/local/bin/
chown prometheus:prometheus /usr/local/bin/prometheus /usr/local/bin/promtool

# Create Prometheus configuration
cat > /etc/prometheus/prometheus.yml <<EOF
global:
  scrape_interval: 15s
  evaluation_interval: 15s

scrape_configs:
  # Prometheus itself
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']
  
  # Application server
  - job_name: 'flask-app'
    static_configs:
      - targets: ['${app_server_ip}:5000']
        labels:
          instance: 'app-server'
          environment: 'dev'
  
  # Node Exporter on app server
  - job_name: 'node-exporter'
    static_configs:
      - targets: ['${app_server_ip}:9100']
        labels:
          instance: 'app-server'
          environment: 'dev'
EOF

chown -R prometheus:prometheus /etc/prometheus

# Create Prometheus systemd service
cat > /etc/systemd/system/prometheus.service <<EOF
[Unit]
Description=Prometheus
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \\
  --config.file=/etc/prometheus/prometheus.yml \\
  --storage.tsdb.path=/var/lib/prometheus/ \\
  --web.console.templates=/opt/prometheus/consoles \\
  --web.console.libraries=/opt/prometheus/console_libraries

Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Start Prometheus
systemctl daemon-reload
systemctl start prometheus
systemctl enable prometheus

# ============================================
# INSTALL GRAFANA
# ============================================

echo "Installing Grafana..."

# Add Grafana repository
wget -q -O - https://packages.grafana.com/gpg.key | apt-key add -
add-apt-repository "deb https://packages.grafana.com/oss/deb stable main"

apt-get update
apt-get install -y grafana

# Start Grafana
systemctl start grafana-server
systemctl enable grafana-server

# Wait for Grafana to start
sleep 10

# Configure Grafana data source (Prometheus)
cat > /tmp/datasource.json <<EOF
{
  "name": "Prometheus",
  "type": "prometheus",
  "url": "http://localhost:9090",
  "access": "proxy",
  "isDefault": true
}
EOF

# Add datasource via API (default admin:admin)
curl -X POST -H "Content-Type: application/json" \
  -d @/tmp/datasource.json \
  http://admin:admin@localhost:3000/api/datasources

echo "==================================="
echo "Monitoring Server Setup Complete!"
echo "==================================="
echo "Access URLs:"
echo "- Prometheus: http://$(curl -s ifconfig.me):9090"
echo "- Grafana: http://$(curl -s ifconfig.me):3000"
echo "  Default login: admin/admin"
echo "==================================="
