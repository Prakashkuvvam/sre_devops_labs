#!/bin/bash
# User data script for Application Server
# This runs automatically when EC2 instance launches

set -e  # Exit on error

# Log everything
exec > >(tee /var/log/user-data.log)
exec 2>&1

echo "==================================="
echo "Starting Application Server Setup"
echo "==================================="

# Update system
echo "Updating system packages..."
apt-get update
apt-get upgrade -y

# Install Python and dependencies
echo "Installing Python and pip..."
apt-get install -y python3 python3-pip python3-venv git wget curl

# Install Node Exporter for system metrics
echo "Installing Prometheus Node Exporter..."
cd /tmp
wget https://github.com/prometheus/node_exporter/releases/download/v1.7.0/node_exporter-1.7.0.linux-amd64.tar.gz
tar xvfz node_exporter-1.7.0.linux-amd64.tar.gz
cp node_exporter-1.7.0.linux-amd64/node_exporter /usr/local/bin/
rm -rf node_exporter-1.7.0*

# Create node_exporter user
useradd --no-create-home --shell /bin/false node_exporter

# Create systemd service for Node Exporter
cat > /etc/systemd/system/node_exporter.service <<EOF
[Unit]
Description=Node Exporter
Wants=network-online.target
After=network-online.target

[Service]
User=node_exporter
Group=node_exporter
Type=simple
ExecStart=/usr/local/bin/node_exporter

[Install]
WantedBy=multi-user.target
EOF

# Start Node Exporter
systemctl daemon-reload
systemctl start node_exporter
systemctl enable node_exporter

# Create application directory
echo "Setting up Flask application..."
mkdir -p /opt/flask-app
cd /opt/flask-app

# Create application files (we'll create these next)
cat > /opt/flask-app/app.py <<'PYEOF'
from flask import Flask, jsonify, request
from prometheus_client import Counter, Histogram, Gauge, generate_latest, REGISTRY
import time
import random
import psutil
import os

app = Flask(__name__)

# Prometheus Metrics
request_count = Counter('app_requests_total', 'Total requests', ['method', 'endpoint', 'status'])
request_duration = Histogram('app_request_duration_seconds', 'Request duration', ['endpoint'])
memory_usage = Gauge('app_memory_usage_bytes', 'Memory usage in bytes')
cpu_usage = Gauge('app_cpu_usage_percent', 'CPU usage percentage')
active_connections = Gauge('app_active_connections', 'Active connections')
health_status = Gauge('app_health_status', 'Health status (1=healthy, 0=unhealthy)')

# Update system metrics periodically
def update_system_metrics():
    memory_usage.set(psutil.virtual_memory().used)
    cpu_usage.set(psutil.cpu_percent(interval=1))
    
# Health status (default healthy)
health_status.set(1)

@app.route('/')
def home():
    update_system_metrics()
    request_count.labels(method='GET', endpoint='/', status='200').inc()
    return jsonify({
        'message': 'DevOps Monitoring Lab - Application Server',
        'status': 'running',
        'version': '1.0.0',
        'endpoints': {
            '/': 'Home',
            '/health': 'Health check',
            '/metrics': 'Prometheus metrics',
            '/api/data': 'Sample API endpoint',
            '/simulate/slow': 'Simulate slow response',
            '/simulate/error': 'Simulate error',
            '/simulate/load': 'Simulate high load'
        }
    })

@app.route('/health')
def health():
    update_system_metrics()
    request_count.labels(method='GET', endpoint='/health', status='200').inc()
    return jsonify({'status': 'healthy', 'uptime': time.time()})

@app.route('/metrics')
def metrics():
    update_system_metrics()
    return generate_latest(REGISTRY)

@app.route('/api/data')
def api_data():
    start_time = time.time()
    update_system_metrics()
    
    # Simulate some processing
    time.sleep(random.uniform(0.1, 0.3))
    
    duration = time.time() - start_time
    request_duration.labels(endpoint='/api/data').observe(duration)
    request_count.labels(method='GET', endpoint='/api/data', status='200').inc()
    
    return jsonify({
        'data': [1, 2, 3, 4, 5],
        'timestamp': time.time(),
        'processing_time': duration
    })

@app.route('/simulate/slow')
def simulate_slow():
    start_time = time.time()
    # Simulate slow response (2-5 seconds)
    sleep_time = random.uniform(2, 5)
    time.sleep(sleep_time)
    
    duration = time.time() - start_time
    request_duration.labels(endpoint='/simulate/slow').observe(duration)
    request_count.labels(method='GET', endpoint='/simulate/slow', status='200').inc()
    
    return jsonify({'message': 'Slow response simulated', 'duration': duration})

@app.route('/simulate/error')
def simulate_error():
    request_count.labels(method='GET', endpoint='/simulate/error', status='500').inc()
    return jsonify({'error': 'Simulated error'}), 500

@app.route('/simulate/load')
def simulate_load():
    start_time = time.time()
    # Simulate CPU load
    result = sum([i**2 for i in range(100000)])
    
    duration = time.time() - start_time
    request_duration.labels(endpoint='/simulate/load').observe(duration)
    request_count.labels(method='GET', endpoint='/simulate/load', status='200').inc()
    
    return jsonify({'message': 'Load simulated', 'result': result, 'duration': duration})

if __name__ == '__main__':
    print("Starting Flask application on port 5000...")
    app.run(host='0.0.0.0', port=5000, debug=False)
PYEOF

# Create requirements.txt
cat > /opt/flask-app/requirements.txt <<EOF
Flask==3.0.0
prometheus-client==0.19.0
psutil==5.9.6
gunicorn==21.2.0
EOF

# Install Python dependencies
pip3 install -r /opt/flask-app/requirements.txt

# Create systemd service for Flask app
cat > /etc/systemd/system/flask-app.service <<EOF
[Unit]
Description=Flask Application
After=network.target

[Service]
User=ubuntu
WorkingDirectory=/opt/flask-app
Environment="PATH=/usr/bin"
ExecStart=/usr/local/bin/gunicorn --workers 3 --bind 0.0.0.0:5000 app:app
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Start Flask application
systemctl daemon-reload
systemctl start flask-app
systemctl enable flask-app

echo "==================================="
echo "Application Server Setup Complete!"
echo "==================================="
echo "Services running:"
echo "- Flask App: http://$(curl -s ifconfig.me):5000"
echo "- Node Exporter: http://$(curl -s ifconfig.me):9100"
echo "==================================="
