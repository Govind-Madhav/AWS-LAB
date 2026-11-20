import json
import os
import boto3
import uuid
import base64
from datetime import datetime, timezone
from decimal import Decimal

# Helper class to convert Decimal to float/int for JSON serialization
class DecimalEncoder(json.JSONEncoder):
    def default(self, obj):
        if isinstance(obj, Decimal):
            return int(obj) if obj % 1 == 0 else float(obj)
        return super(DecimalEncoder, self).default(obj)

dynamodb = boto3.resource('dynamodb')
table_name = os.environ.get('TABLE_NAME', 'cloudops-incidents')
table = dynamodb.Table(table_name)

def build_response(status_code, body, content_type='application/json'):
    headers = {
        'Content-Type': content_type,
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Headers': 'Content-Type,Authorization,X-Amz-Date,X-Api-Key',
        'Access-Control-Allow-Methods': 'GET,POST,PUT,DELETE,OPTIONS'
    }
    return {
        'statusCode': status_code,
        'headers': headers,
        'body': json.dumps(body, cls=DecimalEncoder) if content_type == 'application/json' else body
    }

def seed_sample_incidents_if_empty():
    """Seeds two initial incidents if table is empty for instant demonstration."""
    try:
        scan_res = table.scan(Limit=1)
        if scan_res.get('Count', 0) == 0:
            now = datetime.now(timezone.utc).isoformat()
            sample_1 = {
                'id': 'INC-1001',
                'title': 'High Latency on API Gateway Checkout Route',
                'service': 'API Gateway',
                'priority': 'P2-HIGH',
                'status': 'INVESTIGATING',
                'reporter': 'DevOps SRE Team',
                'description': 'Elevated p99 latency observed on us-east-1 checkout endpoint. Investigating upstream Lambda memory throttling.',
                'created_at': now,
                'updated_at': now
            }
            sample_2 = {
                'id': 'INC-1002',
                'title': 'DynamoDB Read Capacity Auto-scaling Verified',
                'service': 'DynamoDB',
                'priority': 'P4-LOW',
                'status': 'RESOLVED',
                'reporter': 'Database Admin',
                'description': 'Scheduled quarterly load test completed. On-Demand auto-scaling responded with sub-10ms latency.',
                'created_at': now,
                'updated_at': now
            }
            table.put_item(Item=sample_1)
            table.put_item(Item=sample_2)
    except Exception as e:
        print(f"Warning: unable to seed sample incidents: {e}")

def get_html_dashboard():
    return """<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>CloudOps Sentinel | Serverless SRE Incident Management</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@300;400;500;600;700;800&family=JetBrains+Mono:wght@400;500&display=swap" rel="stylesheet">
  <style>
    :root {
      --bg: #090d16;
      --card-bg: rgba(18, 24, 38, 0.7);
      --card-border: rgba(255, 255, 255, 0.08);
      --text-main: #f1f5f9;
      --text-muted: #94a3b8;
      --accent-blue: #38bdf8;
      --accent-purple: #818cf8;
      --p1: #f43f5e;
      --p1-bg: rgba(244, 63, 94, 0.15);
      --p2: #fb923c;
      --p2-bg: rgba(251, 146, 60, 0.15);
      --p3: #facc15;
      --p3-bg: rgba(250, 204, 21, 0.15);
      --p4: #38bdf8;
      --p4-bg: rgba(56, 189, 248, 0.15);
      --resolved: #34d399;
      --resolved-bg: rgba(52, 211, 153, 0.15);
    }
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      font-family: 'Plus Jakarta Sans', -apple-system, BlinkMacSystemFont, sans-serif;
      background: radial-gradient(circle at 10% 10%, rgba(56, 189, 248, 0.07) 0%, transparent 40%),
                  radial-gradient(circle at 90% 90%, rgba(129, 140, 248, 0.07) 0%, transparent 40%),
                  var(--bg);
      color: var(--text-main);
      min-height: 100vh;
      padding: 24px;
    }
    .container { max-width: 1200px; margin: 0 auto; }
    
    /* Header */
    header {
      display: flex;
      justify-content: space-between;
      align-items: center;
      padding: 20px 28px;
      background: var(--card-bg);
      backdrop-filter: blur(16px);
      border: 1px solid var(--card-border);
      border-radius: 20px;
      margin-bottom: 24px;
      box-shadow: 0 10px 30px rgba(0,0,0,0.3);
    }
    .brand { display: flex; align-items: center; gap: 14px; }
    .logo-badge {
      width: 44px; height: 44px; border-radius: 12px;
      background: linear-gradient(135deg, #0284c7, #6366f1);
      display: flex; align-items: center; justify-content: center;
      font-weight: 800; font-size: 20px; color: #fff;
      box-shadow: 0 4px 14px rgba(2, 132, 199, 0.4);
    }
    .brand h1 { font-size: 20px; font-weight: 700; letter-spacing: -0.5px; }
    .brand p { font-size: 12px; color: var(--text-muted); }
    .status-badge {
      display: inline-flex; align-items: center; gap: 8px;
      padding: 6px 14px; border-radius: 999px;
      background: rgba(52, 211, 153, 0.1); border: 1px solid rgba(52, 211, 153, 0.3);
      color: #34d399; font-size: 13px; font-weight: 600;
    }
    .pulse-dot {
      width: 8px; height: 8px; border-radius: 50%; background: #34d399;
      box-shadow: 0 0 10px #34d399; animation: pulse 2s infinite;
    }
    @keyframes pulse { 0% { opacity: 1; transform: scale(1); } 50% { opacity: 0.4; transform: scale(1.2); } 100% { opacity: 1; transform: scale(1); } }

    /* Stats Grid */
    .stats-grid {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
      gap: 16px;
      margin-bottom: 24px;
    }
    .stat-card {
      background: var(--card-bg);
      backdrop-filter: blur(12px);
      border: 1px solid var(--card-border);
      border-radius: 16px;
      padding: 20px;
      position: relative;
      overflow: hidden;
      transition: transform 0.2s, border-color 0.2s;
    }
    .stat-card:hover { transform: translateY(-2px); border-color: rgba(255,255,255,0.15); }
    .stat-label { font-size: 13px; color: var(--text-muted); font-weight: 500; margin-bottom: 6px; }
    .stat-value { font-size: 32px; font-weight: 800; letter-spacing: -1px; }

    /* Actions Bar */
    .controls-bar {
      display: flex;
      justify-content: space-between;
      align-items: center;
      flex-wrap: wrap;
      gap: 12px;
      margin-bottom: 20px;
    }
    .filter-group { display: flex; gap: 8px; }
    .filter-btn {
      background: rgba(255, 255, 255, 0.05);
      border: 1px solid var(--card-border);
      color: var(--text-muted);
      padding: 8px 16px;
      border-radius: 10px;
      font-size: 13px;
      font-weight: 600;
      cursor: pointer;
      transition: all 0.2s;
    }
    .filter-btn.active, .filter-btn:hover {
      background: rgba(56, 189, 248, 0.15);
      color: var(--accent-blue);
      border-color: rgba(56, 189, 248, 0.4);
    }
    .btn-primary {
      background: linear-gradient(135deg, #0284c7, #4f46e5);
      color: #fff;
      border: none;
      padding: 10px 20px;
      border-radius: 12px;
      font-weight: 600;
      font-size: 14px;
      cursor: pointer;
      display: inline-flex; align-items: center; gap: 8px;
      transition: transform 0.2s, box-shadow 0.2s;
      box-shadow: 0 4px 15px rgba(2, 132, 199, 0.3);
    }
    .btn-primary:hover { transform: translateY(-1px); box-shadow: 0 6px 20px rgba(2, 132, 199, 0.5); }

    /* Table */
    .table-container {
      background: var(--card-bg);
      backdrop-filter: blur(16px);
      border: 1px solid var(--card-border);
      border-radius: 18px;
      overflow-x: auto;
      box-shadow: 0 10px 30px rgba(0,0,0,0.25);
    }
    table { width: 100%; border-collapse: collapse; text-align: left; }
    th {
      padding: 16px 20px;
      font-size: 12px;
      font-weight: 700;
      text-transform: uppercase;
      letter-spacing: 0.5px;
      color: var(--text-muted);
      border-bottom: 1px solid var(--card-border);
    }
    td {
      padding: 18px 20px;
      border-bottom: 1px solid rgba(255,255,255,0.04);
      font-size: 14px;
      vertical-align: middle;
    }
    tr:last-child td { border-bottom: none; }
    tr:hover td { background: rgba(255, 255, 255, 0.02); }

    .badge {
      display: inline-flex; align-items: center;
      padding: 4px 10px; border-radius: 6px;
      font-size: 11px; font-weight: 700; letter-spacing: 0.3px;
    }
    .badge-p1 { background: var(--p1-bg); color: var(--p1); border: 1px solid rgba(244, 63, 94, 0.3); }
    .badge-p2 { background: var(--p2-bg); color: var(--p2); border: 1px solid rgba(251, 146, 60, 0.3); }
    .badge-p3 { background: var(--p3-bg); color: var(--p3); border: 1px solid rgba(250, 204, 21, 0.3); }
    .badge-p4 { background: var(--p4-bg); color: var(--p4); border: 1px solid rgba(56, 189, 248, 0.3); }
    .badge-open { background: rgba(244, 63, 94, 0.1); color: #f43f5e; border: 1px solid rgba(244, 63, 94, 0.2); }
    .badge-investigating { background: rgba(251, 146, 60, 0.15); color: #fb923c; border: 1px solid rgba(251, 146, 60, 0.3); }
    .badge-resolved { background: var(--resolved-bg); color: var(--resolved); border: 1px solid rgba(52, 211, 153, 0.3); }

    .inc-id { font-family: 'JetBrains Mono', monospace; font-size: 13px; color: var(--accent-blue); font-weight: 600; }
    .inc-title { font-weight: 600; color: #fff; margin-bottom: 4px; }
    .inc-desc { font-size: 12px; color: var(--text-muted); max-width: 380px; line-height: 1.4; }
    .action-btn {
      background: transparent;
      border: 1px solid var(--card-border);
      color: var(--text-muted);
      padding: 6px 12px;
      border-radius: 8px;
      font-size: 12px;
      font-weight: 600;
      cursor: pointer;
      transition: all 0.2s;
      margin-right: 6px;
    }
    .action-btn:hover { background: rgba(255,255,255,0.08); color: #fff; }
    .action-btn.resolve:hover { background: var(--resolved-bg); color: var(--resolved); border-color: rgba(52,211,153,0.4); }
    .action-btn.del:hover { background: var(--p1-bg); color: var(--p1); border-color: rgba(244,63,94,0.4); }

    /* Modal */
    .modal-backdrop {
      position: fixed; inset: 0; background: rgba(0,0,0,0.7);
      backdrop-filter: blur(8px);
      display: none; align-items: center; justify-content: center;
      padding: 20px; z-index: 999;
    }
    .modal {
      background: #0f172a;
      border: 1px solid var(--card-border);
      border-radius: 20px;
      width: 100%; max-width: 520px;
      padding: 28px;
      box-shadow: 0 20px 40px rgba(0,0,0,0.6);
    }
    .modal-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 20px; }
    .modal-header h2 { font-size: 18px; font-weight: 700; }
    .close-btn { background: none; border: none; font-size: 20px; color: var(--text-muted); cursor: pointer; }
    .form-group { margin-bottom: 16px; }
    .form-group label { display: block; font-size: 12px; font-weight: 600; color: var(--text-muted); margin-bottom: 6px; }
    .form-control {
      width: 100%;
      background: rgba(255,255,255,0.05);
      border: 1px solid var(--card-border);
      padding: 10px 14px;
      border-radius: 10px;
      color: #fff;
      font-size: 14px;
      font-family: inherit;
      outline: none;
      transition: border-color 0.2s;
    }
    .form-control:focus { border-color: var(--accent-blue); background: rgba(255,255,255,0.08); }
    select.form-control { appearance: none; cursor: pointer; }
    select.form-control option { background: #0f172a; color: #fff; }
    .footer-note {
      text-align: center; margin-top: 32px; font-size: 12px; color: var(--text-muted);
    }
  </style>
</head>
<body>
  <div class="container">
    <header>
      <div class="brand">
        <div class="logo-badge">⚡</div>
        <div>
          <h1>CloudOps Sentinel</h1>
          <p>Serverless SRE Incident Management & SLA Operations</p>
        </div>
      </div>
      <div class="status-badge">
        <span class="pulse-dot"></span>
        <span>AWS us-east-1 | 100% Free Tier</span>
      </div>
    </header>

    <div class="stats-grid">
      <div class="stat-card">
        <div class="stat-label">Total Incidents</div>
        <div class="stat-value" id="stat-total" style="color: var(--accent-blue);">0</div>
      </div>
      <div class="stat-card">
        <div class="stat-label">P1 Critical Alerts</div>
        <div class="stat-value" id="stat-p1" style="color: var(--p1);">0</div>
      </div>
      <div class="stat-card">
        <div class="stat-label">Investigating / Open</div>
        <div class="stat-value" id="stat-open" style="color: var(--p2);">0</div>
      </div>
      <div class="stat-card">
        <div class="stat-label">Resolved Incidents</div>
        <div class="stat-value" id="stat-resolved" style="color: var(--resolved);">0</div>
      </div>
    </div>

    <div class="controls-bar">
      <div class="filter-group">
        <button class="filter-btn active" onclick="setFilter('ALL', this)">All Incidents</button>
        <button class="filter-btn" onclick="setFilter('ACTIVE', this)">Active Only</button>
        <button class="filter-btn" onclick="setFilter('P1', this)">P1 Critical</button>
        <button class="filter-btn" onclick="setFilter('RESOLVED', this)">Resolved</button>
      </div>
      <button class="btn-primary" onclick="openModal()">
        <span>+</span> Report Incident
      </button>
    </div>

    <div class="table-container">
      <table>
        <thead>
          <tr>
            <th>Incident ID</th>
            <th>Service & Details</th>
            <th>Priority</th>
            <th>Status</th>
            <th>Reported By</th>
            <th style="text-align: right;">Actions</th>
          </tr>
        </thead>
        <tbody id="incidents-body">
          <tr><td colspan="6" style="text-align:center; padding: 40px; color: var(--text-muted);">Loading incidents from DynamoDB...</td></tr>
        </tbody>
      </table>
    </div>

    <div class="footer-note">
      Architecture: Amazon API Gateway HTTP v2 ➔ AWS Lambda (Python 3.11) ➔ Amazon DynamoDB (On-Demand PAY_PER_REQUEST, $0 Idle Cost)
    </div>
  </div>

  <!-- Incident Modal -->
  <div class="modal-backdrop" id="incidentModal">
    <div class="modal">
      <div class="modal-header">
        <h2>Report New Incident</h2>
        <button class="close-btn" onclick="closeModal()">&times;</button>
      </div>
      <form id="incidentForm" onsubmit="createIncident(event)">
        <div class="form-group">
          <label>Incident Title *</label>
          <input type="text" id="incTitle" class="form-control" placeholder="e.g., API Gateway Throttling on /auth route" required>
        </div>
        <div class="form-group">
          <label>Service Affected *</label>
          <select id="incService" class="form-control" required>
            <option value="API Gateway">API Gateway</option>
            <option value="AWS Lambda">AWS Lambda</option>
            <option value="DynamoDB">Amazon DynamoDB</option>
            <option value="VPC & Networking">VPC & Networking</option>
            <option value="IAM & Auth">IAM & Auth</option>
            <option value="EC2 Fleet">EC2 Compute Fleet</option>
          </select>
        </div>
        <div class="form-group">
          <label>Priority Severity *</label>
          <select id="incPriority" class="form-control" required>
            <option value="P1-CRITICAL">P1 - Critical (System Outage)</option>
            <option value="P2-HIGH">P2 - High (Degraded Performance)</option>
            <option value="P3-MEDIUM" selected>P3 - Medium (Minor Issue)</option>
            <option value="P4-LOW">P4 - Low (Informational / Maintenance)</option>
          </select>
        </div>
        <div class="form-group">
          <label>Reporter (Name / Email) *</label>
          <input type="text" id="incReporter" class="form-control" placeholder="e.g., SRE On-Call Engineer" required>
        </div>
        <div class="form-group">
          <label>Description *</label>
          <textarea id="incDesc" class="form-control" rows="3" placeholder="Symptoms, observed error rates, or root cause hypothesis..." required></textarea>
        </div>
        <button type="submit" class="btn-primary" style="width: 100%; justify-content: center;" id="submitBtn">
          Submit to DynamoDB
        </button>
      </form>
    </div>
  </div>

  <script>
    let allIncidents = [];
    let currentFilter = 'ALL';

    async function fetchIncidents() {
      try {
        const res = await fetch('/api/incidents');
        const data = await res.json();
        allIncidents = data.incidents || [];
        renderStats(data.stats || {});
        renderTable();
      } catch (err) {
        console.error('Failed to load incidents', err);
        document.getElementById('incidents-body').innerHTML = `
          <tr><td colspan="6" style="text-align:center; color:#f43f5e; padding:30px;">
            Failed to connect to API Gateway endpoint. Please refresh.
          </td></tr>`;
      }
    }

    function renderStats(stats) {
      document.getElementById('stat-total').innerText = stats.total || 0;
      document.getElementById('stat-p1').innerText = stats.p1 || 0;
      document.getElementById('stat-open').innerText = (stats.open || 0) + (stats.investigating || 0);
      document.getElementById('stat-resolved').innerText = stats.resolved || 0;
    }

    function setFilter(filter, btn) {
      currentFilter = filter;
      document.querySelectorAll('.filter-btn').forEach(b => b.classList.remove('active'));
      btn.classList.add('active');
      renderTable();
    }

    function renderTable() {
      let filtered = allIncidents;
      if (currentFilter === 'ACTIVE') {
        filtered = allIncidents.filter(i => i.status !== 'RESOLVED' && i.status !== 'CLOSED');
      } else if (currentFilter === 'P1') {
        filtered = allIncidents.filter(i => i.priority.startsWith('P1'));
      } else if (currentFilter === 'RESOLVED') {
        filtered = allIncidents.filter(i => i.status === 'RESOLVED' || i.status === 'CLOSED');
      }

      const tbody = document.getElementById('incidents-body');
      if (filtered.length === 0) {
        tbody.innerHTML = `<tr><td colspan="6" style="text-align:center; padding:30px; color:var(--text-muted);">No incidents found matching current filter.</td></tr>`;
        return;
      }

      tbody.innerHTML = filtered.map(inc => {
        let pClass = 'badge-p3';
        if (inc.priority.includes('P1')) pClass = 'badge-p1';
        else if (inc.priority.includes('P2')) pClass = 'badge-p2';
        else if (inc.priority.includes('P4')) pClass = 'badge-p4';

        let sClass = 'badge-open';
        if (inc.status === 'INVESTIGATING') sClass = 'badge-investigating';
        else if (inc.status === 'RESOLVED' || inc.status === 'CLOSED') sClass = 'badge-resolved';

        return `
          <tr>
            <td><span class="inc-id">${inc.id}</span></td>
            <td>
              <div class="inc-title">${escapeHtml(inc.title)}</div>
              <div class="inc-desc"><strong>[${escapeHtml(inc.service || 'System')}]</strong> ${escapeHtml(inc.description)}</div>
            </td>
            <td><span class="badge ${pClass}">${inc.priority}</span></td>
            <td><span class="badge ${sClass}">${inc.status}</span></td>
            <td style="color: var(--text-muted); font-size:13px;">${escapeHtml(inc.reporter || 'System')}</td>
            <td style="text-align: right; white-space: nowrap;">
              ${inc.status !== 'RESOLVED' ? `<button class="action-btn resolve" onclick="updateStatus('${inc.id}', 'RESOLVED')">Resolve</button>` : ''}
              ${inc.status === 'OPEN' ? `<button class="action-btn" onclick="updateStatus('${inc.id}', 'INVESTIGATING')">Investigate</button>` : ''}
              <button class="action-btn del" onclick="deleteIncident('${inc.id}')">Delete</button>
            </td>
          </tr>
        `;
      }).join('');
    }

    function escapeHtml(str) {
      if (!str) return '';
      return String(str).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
    }

    async function createIncident(e) {
      e.preventDefault();
      const btn = document.getElementById('submitBtn');
      btn.disabled = true;
      btn.innerText = 'Creating in DynamoDB...';

      const payload = {
        title: document.getElementById('incTitle').value,
        service: document.getElementById('incService').value,
        priority: document.getElementById('incPriority').value,
        reporter: document.getElementById('incReporter').value,
        description: document.getElementById('incDesc').value
      };

      try {
        const res = await fetch('/api/incidents', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(payload)
        });
        if (res.ok) {
          closeModal();
          document.getElementById('incidentForm').reset();
          await fetchIncidents();
        } else {
          alert('Error logging incident');
        }
      } catch (err) {
        alert('Request failed');
      } finally {
        btn.disabled = false;
        btn.innerText = 'Submit to DynamoDB';
      }
    }

    async function updateStatus(id, newStatus) {
      try {
        const res = await fetch(`/api/incidents/${id}`, {
          method: 'PUT',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ status: newStatus })
        });
        if (res.ok) {
          await fetchIncidents();
        }
      } catch (err) {
        alert('Failed to update incident status');
      }
    }

    async function deleteIncident(id) {
      if (!confirm(`Are you sure you want to delete incident ${id}?`)) return;
      try {
        const res = await fetch(`/api/incidents/${id}`, { method: 'DELETE' });
        if (res.ok) {
          await fetchIncidents();
        }
      } catch (err) {
        alert('Failed to delete incident');
      }
    }

    function openModal() { document.getElementById('incidentModal').style.display = 'flex'; }
    function closeModal() { document.getElementById('incidentModal').style.display = 'none'; }

    // Initial load
    fetchIncidents();
  </script>
</body>
</html>"""

def lambda_handler(event, context):
    print("Received event:", json.dumps(event))
    
    # HTTP API v2 payload format provides rawPath and requestContext.http.method
    raw_path = event.get('rawPath', event.get('path', '/'))
    http_context = event.get('requestContext', {}).get('http', {})
    method = http_context.get('method', event.get('httpMethod', 'GET'))

    # Handle OPTIONS preflight for CORS
    if method == 'OPTIONS':
        return build_response(200, {'message': 'OK'})

    # 1. Root route: Serve the embedded HTML SRE Dashboard
    if raw_path == '/' or raw_path == '':
        return build_response(200, get_html_dashboard(), content_type='text/html; charset=utf-8')

    # 2. REST API Route: GET /api/incidents
    if raw_path == '/api/incidents' and method == 'GET':
        seed_sample_incidents_if_empty()
        scan_result = table.scan()
        items = scan_result.get('Items', [])
        
        # Sort items descending by created_at
        items.sort(key=lambda x: x.get('created_at', ''), reverse=True)

        # Calculate statistics
        total = len(items)
        p1_count = sum(1 for i in items if 'P1' in i.get('priority', ''))
        open_count = sum(1 for i in items if i.get('status') == 'OPEN')
        investigating_count = sum(1 for i in items if i.get('status') == 'INVESTIGATING')
        resolved_count = sum(1 for i in items if i.get('status') in ['RESOLVED', 'CLOSED'])

        stats = {
            'total': total,
            'p1': p1_count,
            'open': open_count,
            'investigating': investigating_count,
            'resolved': resolved_count
        }

        return build_response(200, {
            'stats': stats,
            'incidents': items
        })

    # 3. REST API Route: POST /api/incidents (Create Incident)
    if raw_path == '/api/incidents' and method == 'POST':
        body_raw = event.get('body', '{}')
        if event.get('isBase64Encoded', False):
            body_raw = base64.b64decode(body_raw).decode('utf-8')
        
        try:
            body = json.loads(body_raw) if isinstance(body_raw, str) else body_raw
        except Exception:
            return build_response(400, {'error': 'Invalid JSON body'})

        now = datetime.now(timezone.utc).isoformat()
        # Generate clean human-readable incident ID: INC-xxxx
        short_id = str(uuid.uuid4())[:4].upper()
        incident_id = f"INC-{datetime.now().strftime('%m%d')}-{short_id}"

        new_item = {
            'id': incident_id,
            'title': body.get('title', 'Untitled Incident'),
            'service': body.get('service', 'General'),
            'priority': body.get('priority', 'P3-MEDIUM'),
            'status': 'OPEN',
            'reporter': body.get('reporter', 'Anonymous Engineer'),
            'description': body.get('description', ''),
            'created_at': now,
            'updated_at': now
        }

        table.put_item(Item=new_item)
        return build_response(201, {'message': 'Incident logged successfully', 'incident': new_item})

    # 4. REST API Route: PUT /api/incidents/{id} (Update Incident Status)
    if raw_path.startswith('/api/incidents/') and method == 'PUT':
        incident_id = raw_path.split('/')[-1]
        body_raw = event.get('body', '{}')
        if event.get('isBase64Encoded', False):
            body_raw = base64.b64decode(body_raw).decode('utf-8')
        
        try:
            body = json.loads(body_raw) if isinstance(body_raw, str) else body_raw
        except Exception:
            return build_response(400, {'error': 'Invalid JSON body'})

        new_status = body.get('status', 'INVESTIGATING')
        now = datetime.now(timezone.utc).isoformat()

        table.update_item(
            Key={'id': incident_id},
            UpdateExpression="SET #st = :status, updated_at = :updated_at",
            ExpressionAttributeNames={'#st': 'status'},
            ExpressionAttributeValues={
                ':status': new_status,
                ':updated_at': now
            }
        )
        return build_response(200, {'message': 'Incident updated', 'id': incident_id, 'status': new_status})

    # 5. REST API Route: DELETE /api/incidents/{id} (Remove Incident)
    if raw_path.startswith('/api/incidents/') and method == 'DELETE':
        incident_id = raw_path.split('/')[-1]
        table.delete_item(Key={'id': incident_id})
        return build_response(200, {'message': 'Incident deleted successfully', 'id': incident_id})

    # Fallback for unrecognized endpoints
    return build_response(404, {'error': 'Endpoint not found', 'path': raw_path, 'method': method})
