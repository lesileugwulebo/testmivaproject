#!/bin/bash
set -e

BASE="$HOME/verdad-dashboard"
WEB="$BASE/web"
API="$BASE/api"

echo "Installing dependencies..."
sudo apt update -y
sudo apt install -y python3 python3-pip python3-venv curl

mkdir -p "$WEB" "$API"

echo "Creating Flask API..."

cd "$API"
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip
pip install flask gunicorn flask-cors

cat > app.py <<'EOF'
from flask import Flask, jsonify
from flask_cors import CORS
from datetime import datetime
import socket

app = Flask(__name__)
CORS(app)

inventory = [
    {"id": 1, "item": "Network Switch", "category": "Networking", "quantity": 18, "minimum": 10, "location": "Lagos"},
    {"id": 2, "item": "IP Camera", "category": "Security", "quantity": 42, "minimum": 20, "location": "Abuja"},
    {"id": 3, "item": "Wireless Access Point", "category": "Networking", "quantity": 25, "minimum": 15, "location": "Port Harcourt"},
    {"id": 4, "item": "Firewall Appliance", "category": "Security", "quantity": 8, "minimum": 10, "location": "Lagos"},
    {"id": 5, "item": "Fiber SFP Module", "category": "Networking", "quantity": 34, "minimum": 15, "location": "Imo"},
    {"id": 6, "item": "PoE Injector", "category": "Power", "quantity": 12, "minimum": 10, "location": "Abuja"},
    {"id": 7, "item": "Rack UPS", "category": "Power", "quantity": 5, "minimum": 5, "location": "Port Harcourt"},
    {"id": 8, "item": "CAT6 Cable Box", "category": "Cabling", "quantity": 30, "minimum": 12, "location": "Lagos"}
]

@app.route("/")
def home():
    return jsonify({
        "application": "Verdad Solutions Inventory API",
        "environment": "Local Laboratory",
        "status": "running"
    })

@app.route("/health")
def health():
    return jsonify({
        "status": "healthy",
        "hostname": socket.gethostname(),
        "environment": "local",
        "timestamp": datetime.now().isoformat()
    })

@app.route("/inventory")
def get_inventory():
    return jsonify(inventory)

@app.route("/summary")
def summary():
    total_units = sum(i["quantity"] for i in inventory)
    low_stock = sum(1 for i in inventory if i["quantity"] < i["minimum"])
    locations = len(set(i["location"] for i in inventory))

    return jsonify({
        "total_products": len(inventory),
        "total_units": total_units,
        "low_stock": low_stock,
        "locations": locations
    })

@app.route("/locations")
def locations():
    result = {}

    for item in inventory:
        location = item["location"]
        if location not in result:
            result[location] = {
                "products": 0,
                "units": 0
            }

        result[location]["products"] += 1
        result[location]["units"] += item["quantity"]

    return jsonify(result)

@app.route("/status")
def status():
    return jsonify({
        "web_tier": "online",
        "application_tier": "online",
        "database_tier": "simulated",
        "identity_tier": "not connected",
        "environment": "local laboratory"
    })

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
EOF

echo "Creating frontend..."

cat > "$WEB/index.html" <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Verdad Solutions Inventory Dashboard</title>

<style>
* {
    box-sizing: border-box;
}

body {
    margin: 0;
    font-family: Arial, Helvetica, sans-serif;
    background: #f4f7fb;
    color: #1f2937;
}

.sidebar {
    width: 230px;
    background: #102a43;
    color: white;
    position: fixed;
    top: 0;
    bottom: 0;
    padding: 28px 20px;
}

.logo {
    font-size: 22px;
    font-weight: bold;
    margin-bottom: 8px;
}

.subtitle {
    font-size: 12px;
    opacity: .7;
    margin-bottom: 38px;
}

.menu {
    margin-top: 10px;
}

.menu-item {
    padding: 13px 12px;
    border-radius: 7px;
    margin-bottom: 8px;
    background: rgba(255,255,255,.05);
}

.menu-item.active {
    background: #1f5f99;
}

.main {
    margin-left: 230px;
    padding: 30px;
}

.header {
    display: flex;
    justify-content: space-between;
    align-items: center;
}

.header h1 {
    margin-bottom: 4px;
}

.header p {
    color: #64748b;
    margin-top: 0;
}

.badge {
    background: #dcfce7;
    color: #166534;
    padding: 8px 14px;
    border-radius: 20px;
    font-weight: bold;
}

.cards {
    display: grid;
    grid-template-columns: repeat(4, 1fr);
    gap: 18px;
    margin: 28px 0;
}

.card {
    background: white;
    border-radius: 12px;
    padding: 22px;
    box-shadow: 0 3px 12px rgba(0,0,0,.06);
}

.card-title {
    color: #64748b;
    font-size: 13px;
}

.card-value {
    font-size: 32px;
    font-weight: bold;
    margin-top: 10px;
}

.section {
    background: white;
    border-radius: 12px;
    padding: 24px;
    margin-bottom: 22px;
    box-shadow: 0 3px 12px rgba(0,0,0,.05);
}

.section h2 {
    margin-top: 0;
    font-size: 19px;
}

table {
    width: 100%;
    border-collapse: collapse;
}

th {
    text-align: left;
    background: #f8fafc;
    padding: 13px;
    color: #475569;
    font-size: 13px;
}

td {
    padding: 13px;
    border-top: 1px solid #e5e7eb;
}

.stock-good {
    color: #15803d;
    font-weight: bold;
}

.stock-low {
    color: #b91c1c;
    font-weight: bold;
}

.status-grid {
    display: grid;
    grid-template-columns: repeat(4, 1fr);
    gap: 14px;
}

.status-box {
    border: 1px solid #e5e7eb;
    padding: 16px;
    border-radius: 10px;
}

.online {
    color: #15803d;
    font-weight: bold;
}

.offline {
    color: #b91c1c;
    font-weight: bold;
}

.location-grid {
    display: grid;
    grid-template-columns: repeat(4, 1fr);
    gap: 14px;
}

.location {
    padding: 16px;
    background: #f8fafc;
    border-radius: 10px;
}

.location strong {
    display: block;
    margin-bottom: 6px;
}

.footer {
    text-align: center;
    color: #94a3b8;
    font-size: 12px;
    padding: 15px;
}

@media (max-width: 900px) {
    .sidebar {
        display: none;
    }

    .main {
        margin-left: 0;
    }

    .cards,
    .location-grid,
    .status-grid {
        grid-template-columns: repeat(2, 1fr);
    }
}

@media (max-width: 550px) {
    .cards,
    .location-grid,
    .status-grid {
        grid-template-columns: 1fr;
    }

    .main {
        padding: 18px;
    }

    table {
        font-size: 12px;
    }
}
</style>
</head>

<body>

<div class="sidebar">
    <div class="logo">Verdad Solutions</div>
    <div class="subtitle">Enterprise Inventory Platform</div>

    <div class="menu">
        <div class="menu-item active">Dashboard</div>
        <div class="menu-item">Inventory</div>
        <div class="menu-item">Sites</div>
        <div class="menu-item">Cloud Status</div>
        <div class="menu-item">Security</div>
    </div>
</div>

<div class="main">

    <div class="header">
        <div>
            <h1>Inventory Dashboard</h1>
            <p>AWS–GCP Multi-Cloud Laboratory Workload</p>
        </div>

        <div class="badge" id="apiBadge">
            Checking API...
        </div>
    </div>

    <div class="cards">
        <div class="card">
            <div class="card-title">PRODUCT TYPES</div>
            <div class="card-value" id="products">-</div>
        </div>

        <div class="card">
            <div class="card-title">TOTAL STOCK UNITS</div>
            <div class="card-value" id="units">-</div>
        </div>

        <div class="card">
            <div class="card-title">LOW STOCK ITEMS</div>
            <div class="card-value" id="lowStock">-</div>
        </div>

        <div class="card">
            <div class="card-title">ENTERPRISE SITES</div>
            <div class="card-value" id="locationsCount">-</div>
        </div>
    </div>

    <div class="section">
        <h2>Inventory Overview</h2>

        <table>
            <thead>
                <tr>
                    <th>Item</th>
                    <th>Category</th>
                    <th>Location</th>
                    <th>Quantity</th>
                    <th>Status</th>
                </tr>
            </thead>

            <tbody id="inventoryTable">
            </tbody>
        </table>
    </div>

    <div class="section">
        <h2>Site Distribution</h2>
        <div class="location-grid" id="locationGrid"></div>
    </div>

    <div class="section">
        <h2>Application Health</h2>

        <div class="status-grid">
            <div class="status-box">
                <strong>Web Tier</strong>
                <p class="online">ONLINE</p>
            </div>

            <div class="status-box">
                <strong>API Tier</strong>
                <p id="apiTier">Checking...</p>
            </div>

            <div class="status-box">
                <strong>Database Tier</strong>
                <p>SIMULATED</p>
            </div>

            <div class="status-box">
                <strong>Identity Layer</strong>
                <p>LOCAL TEST</p>
            </div>
        </div>
    </div>

    <div class="footer">
        Verdad Solutions | Secure AWS–GCP Multi-Cloud Architecture Laboratory
    </div>

</div>

<script>
const API = "http://localhost:8080";

async function getSummary() {
    const response = await fetch(API + "/summary");
    const data = await response.json();

    document.getElementById("products").innerText = data.total_products;
    document.getElementById("units").innerText = data.total_units;
    document.getElementById("lowStock").innerText = data.low_stock;
    document.getElementById("locationsCount").innerText = data.locations;
}

async function getInventory() {
    const response = await fetch(API + "/inventory");
    const items = await response.json();

    const table = document.getElementById("inventoryTable");

    items.forEach(item => {
        let status;
        let statusClass;

        if (item.quantity < item.minimum) {
            status = "Low Stock";
            statusClass = "stock-low";
        } else {
            status = "Available";
            statusClass = "stock-good";
        }

        table.innerHTML += `
            <tr>
                <td>${item.item}</td>
                <td>${item.category}</td>
                <td>${item.location}</td>
                <td>${item.quantity}</td>
                <td class="${statusClass}">${status}</td>
            </tr>
        `;
    });
}

async function getLocations() {
    const response = await fetch(API + "/locations");
    const locations = await response.json();

    const grid = document.getElementById("locationGrid");

    for (const location in locations) {
        grid.innerHTML += `
            <div class="location">
                <strong>${location}</strong>
                ${locations[location].products} product types<br>
                ${locations[location].units} stock units
            </div>
        `;
    }
}

async function checkHealth() {
    try {
        const response = await fetch(API + "/health");
        const data = await response.json();

        if (data.status === "healthy") {
            document.getElementById("apiBadge").innerText = "API ONLINE";
            document.getElementById("apiTier").innerText = "ONLINE";
            document.getElementById("apiTier").className = "online";
        }
    }
    catch (error) {
        document.getElementById("apiBadge").innerText = "API OFFLINE";
        document.getElementById("apiTier").innerText = "OFFLINE";
        document.getElementById("apiTier").className = "offline";
    }
}

getSummary();
getInventory();
getLocations();
checkHealth();
</script>

</body>
</html>
EOF

echo "Starting API..."

pkill -f "gunicorn.*app:app" 2>/dev/null || true
cd "$API"

nohup "$API/venv/bin/gunicorn" \
    --workers 2 \
    --bind 0.0.0.0:8080 \
    app:app \
    > "$API/api.log" 2>&1 &

echo "Starting web server..."

pkill -f "http.server 8000" 2>/dev/null || true
cd "$WEB"

nohup python3 -m http.server 8000 \
    --bind 0.0.0.0 \
    > "$WEB/web.log" 2>&1 &

sleep 3

echo
echo "================================================"
echo " VERDAD SOLUTIONS INVENTORY DASHBOARD READY"
echo "================================================"
echo
echo "Dashboard:"
echo "   http://localhost:8000"
echo
echo "API:"
echo "   http://localhost:8080"
echo
echo "Health:"
echo "   http://localhost:8080/health"
echo
echo "Inventory API:"
echo "   http://localhost:8080/inventory"
echo
echo "Summary API:"
echo "   http://localhost:8080/summary"
echo
echo "Testing API..."
curl -s http://localhost:8080/health
echo
echo
echo "Done."