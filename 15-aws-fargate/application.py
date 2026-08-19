from flask import Flask, jsonify, request, render_template_string
import os
import sys
import platform
import socket
import json
import uuid
from datetime import datetime
import boto3
from botocore.exceptions import BotoCoreError, ClientError

application = Flask(__name__)

# Track startup time for uptime calculation
START_TIME = datetime.now()

def get_s3_client():
    region = os.environ.get("AWS_REGION", "us-east-1")
    try:
        return boto3.client("s3", region_name=region)
    except Exception as e:
        print(f"Error initializing S3 client: {e}", file=sys.stderr)
        return None

@application.route('/health', methods=['GET'])
def health_check():
    return jsonify({
        "status": "healthy",
        "service": "aws-fargate-tic-tac-toe",
        "timestamp": datetime.utcnow().isoformat(),
        "hostname": socket.gethostname(),
        "s3_bucket": os.environ.get("S3_BUCKET_NAME", "Not Configured")
    }), 200

@application.route('/api/save-game', methods=['POST'])
def save_game():
    bucket = os.environ.get("S3_BUCKET_NAME")
    if not bucket:
        return jsonify({"status": "error", "message": "S3_BUCKET_NAME environment variable not set"}), 400

    data = request.get_json() or {}
    winner = data.get("winner", "Unknown")
    board = data.get("board", [])
    scores = data.get("scores", {})

    timestamp_str = datetime.utcnow().strftime("%Y%m%d_%H%M%S")
    game_id = str(uuid.uuid4())[:8]
    filename = f"games/game_{timestamp_str}_{game_id}.json"

    payload = {
        "game_id": game_id,
        "timestamp": datetime.utcnow().isoformat() + "Z",
        "winner": winner,
        "board": board,
        "scores": scores,
        "container_hostname": socket.gethostname()
    }

    s3 = get_s3_client()
    if not s3:
        return jsonify({"status": "error", "message": "Could not initialize AWS S3 client"}), 500

    try:
        s3.put_object(
            Bucket=bucket,
            Key=filename,
            Body=json.dumps(payload, indent=2),
            ContentType="application/json"
        )
        return jsonify({
            "status": "success",
            "message": f"Game state saved to S3 bucket '{bucket}'",
            "s3_bucket": bucket,
            "s3_key": filename,
            "game_id": game_id
        }), 200
    except (BotoCoreError, ClientError) as e:
        return jsonify({"status": "error", "message": str(e)}), 500

@application.route('/api/game-history', methods=['GET'])
def game_history():
    bucket = os.environ.get("S3_BUCKET_NAME")
    if not bucket:
        return jsonify({"status": "error", "message": "S3_BUCKET_NAME environment variable not set", "games": []}), 400

    s3 = get_s3_client()
    if not s3:
        return jsonify({"status": "error", "message": "Could not initialize AWS S3 client", "games": []}), 500

    try:
        response = s3.list_objects_v2(Bucket=bucket, Prefix="games/")
        objects = response.get("Contents", [])
        # Sort newest first
        objects = sorted(objects, key=lambda x: x["LastModified"], reverse=True)

        games = []
        for obj in objects[:10]:
            try:
                res = s3.get_object(Bucket=bucket, Key=obj["Key"])
                content = json.loads(res["Body"].read().decode('utf-8'))
                games.append(content)
            except Exception:
                continue

        return jsonify({
            "status": "success",
            "bucket": bucket,
            "total_objects": len(objects),
            "games": games
        }), 200
    except (BotoCoreError, ClientError) as e:
        return jsonify({"status": "error", "message": str(e), "games": []}), 500

@application.route('/')
def index():
    # If client requests JSON (e.g. curl or API request)
    if request.accept_mimetypes.accept_json and not request.accept_mimetypes.accept_html:
        return jsonify({
            "service": "AWS Fargate Tic-Tac-Toe Web App",
            "status": "online",
            "developer": {
                "name": "Govind Madhav",
                "github": "github.com/Govind-Madhav",
                "email": "govindmadhav.work@gmail.com"
            },
            "aws_environment": {
                "service": "AWS ECS Fargate",
                "region": os.environ.get("AWS_REGION", "us-east-1"),
                "container_hostname": socket.gethostname(),
                "s3_bucket": os.environ.get("S3_BUCKET_NAME", "Not Configured")
            },
            "platform": {
                "python_version": platform.python_version(),
                "os": platform.system()
            }
        })

    uptime = str(datetime.now() - START_TIME).split('.')[0]
    hostname = socket.gethostname()
    aws_region = os.environ.get("AWS_REGION", "us-east-1")
    s3_bucket = os.environ.get("S3_BUCKET_NAME", "Not Configured")

    html_template = """<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>AWS Fargate | 2-Player Tic-Tac-Toe</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;500;600;700;800&family=JetBrains+Mono:wght@400;500&display=swap" rel="stylesheet">
    <style>
        :root {
            --bg-gradient: radial-gradient(circle at 50% 0%, #0d1b3e 0%, #030712 100%);
            --card-bg: rgba(255, 255, 255, 0.03);
            --card-border: rgba(255, 255, 255, 0.08);
            --text-primary: #f3f4f6;
            --text-secondary: #9ca3af;
            --accent-x: #38bdf8;
            --accent-o: #f472b6;
            --accent-gold: #fbbf24;
            --cell-bg: rgba(255, 255, 255, 0.04);
            --cell-hover: rgba(255, 255, 255, 0.08);
            --glow-x: 0 0 20px rgba(56, 189, 248, 0.4);
            --glow-o: 0 0 20px rgba(244, 114, 182, 0.4);
        }

        * {
            box-sizing: border-box;
            margin: 0;
            padding: 0;
        }

        body {
            font-family: 'Outfit', sans-serif;
            background: var(--bg-gradient);
            color: var(--text-primary);
            min-height: 100vh;
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: space-between;
            padding: 30px 20px;
        }

        .container {
            max-width: 540px;
            width: 100%;
            display: flex;
            flex-direction: column;
            align-items: center;
            gap: 20px;
        }

        header {
            text-align: center;
            width: 100%;
        }

        .badge {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            padding: 6px 14px;
            border-radius: 9999px;
            background: rgba(56, 189, 248, 0.1);
            border: 1px solid rgba(56, 189, 248, 0.3);
            color: var(--accent-x);
            font-size: 0.85rem;
            font-weight: 600;
            margin-bottom: 12px;
            text-transform: uppercase;
            letter-spacing: 1px;
        }

        .pulse-dot {
            width: 8px;
            height: 8px;
            border-radius: 50%;
            background-color: #34d399;
            box-shadow: 0 0 10px #34d399;
            animation: pulse 2s infinite;
        }

        @keyframes pulse {
            0% { transform: scale(0.95); box-shadow: 0 0 0 0 rgba(52, 211, 153, 0.7); }
            70% { transform: scale(1); box-shadow: 0 0 0 8px rgba(52, 211, 153, 0); }
            100% { transform: scale(0.95); box-shadow: 0 0 0 0 rgba(52, 211, 153, 0); }
        }

        h1 {
            font-size: 2.2rem;
            font-weight: 800;
            background: linear-gradient(135deg, #ffffff 0%, #94a3b8 100%);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            margin-bottom: 6px;
        }

        p.subtitle {
            color: var(--text-secondary);
            font-size: 0.95rem;
        }

        /* Scoreboard */
        .scoreboard {
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            gap: 12px;
            width: 100%;
            background: var(--card-bg);
            border: 1px solid var(--card-border);
            border-radius: 16px;
            padding: 16px;
            backdrop-filter: blur(12px);
        }

        .score-box {
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            padding: 10px;
            border-radius: 12px;
            background: rgba(255, 255, 255, 0.02);
            border: 1px solid rgba(255, 255, 255, 0.04);
            transition: transform 0.2s ease;
        }

        .score-box.player-x { border-color: rgba(56, 189, 248, 0.3); }
        .score-box.player-o { border-color: rgba(244, 114, 182, 0.3); }

        .score-label {
            font-size: 0.8rem;
            color: var(--text-secondary);
            font-weight: 500;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            margin-bottom: 4px;
        }

        .score-value {
            font-size: 1.6rem;
            font-weight: 800;
            font-family: 'JetBrains Mono', monospace;
        }

        .player-x .score-value { color: var(--accent-x); }
        .player-o .score-value { color: var(--accent-o); }
        .ties .score-value { color: var(--accent-gold); }

        /* Turn Indicator */
        .turn-banner {
            width: 100%;
            padding: 12px 20px;
            border-radius: 12px;
            background: var(--card-bg);
            border: 1px solid var(--card-border);
            text-align: center;
            font-size: 1.1rem;
            font-weight: 600;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 10px;
            transition: all 0.3s ease;
        }

        .turn-banner span.symbol-x { color: var(--accent-x); text-shadow: var(--glow-x); font-weight: 800; }
        .turn-banner span.symbol-o { color: var(--accent-o); text-shadow: var(--glow-o); font-weight: 800; }

        /* Game Board */
        .board {
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            gap: 12px;
            width: 100%;
            aspect-ratio: 1 / 1;
            background: var(--card-bg);
            border: 1px solid var(--card-border);
            border-radius: 20px;
            padding: 16px;
            backdrop-filter: blur(16px);
            box-shadow: 0 20px 50px rgba(0, 0, 0, 0.5);
        }

        .cell {
            background: var(--cell-bg);
            border: 1px solid var(--card-border);
            border-radius: 14px;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 3rem;
            font-weight: 800;
            cursor: pointer;
            user-select: none;
            transition: all 0.2s cubic-bezier(0.4, 0, 0.2, 1);
        }

        .cell:hover:not(.taken) {
            background: var(--cell-hover);
            border-color: rgba(255, 255, 255, 0.2);
            transform: translateY(-2px);
        }

        .cell.x {
            color: var(--accent-x);
            text-shadow: var(--glow-x);
        }

        .cell.o {
            color: var(--accent-o);
            text-shadow: var(--glow-o);
        }

        .cell.win {
            background: rgba(255, 255, 255, 0.12);
            animation: winPulse 1s infinite alternate;
        }

        @keyframes winPulse {
            from { transform: scale(1); }
            to { transform: scale(1.05); }
        }

        /* Controls */
        .controls {
            display: flex;
            gap: 12px;
            width: 100%;
        }

        .btn {
            flex: 1;
            padding: 14px 20px;
            border-radius: 12px;
            border: 1px solid var(--card-border);
            background: rgba(255, 255, 255, 0.05);
            color: var(--text-primary);
            font-family: inherit;
            font-size: 0.95rem;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.2s ease;
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
        }

        .btn-sm {
            padding: 6px 12px;
            font-size: 0.8rem;
            border-radius: 8px;
            flex: none;
        }

        .btn:hover {
            background: rgba(255, 255, 255, 0.1);
            border-color: rgba(255, 255, 255, 0.2);
            transform: translateY(-2px);
        }

        .btn-primary {
            background: linear-gradient(135deg, #38bdf8 0%, #2563eb 100%);
            border: none;
            color: #ffffff;
            box-shadow: 0 4px 15px rgba(56, 189, 248, 0.3);
        }

        .btn-primary:hover {
            background: linear-gradient(135deg, #60a5fa 0%, #1d4ed8 100%);
            box-shadow: 0 6px 20px rgba(56, 189, 248, 0.5);
        }

        /* S3 Panel */
        .s3-panel {
            width: 100%;
            background: var(--card-bg);
            border: 1px solid var(--card-border);
            border-radius: 16px;
            padding: 16px;
            backdrop-filter: blur(12px);
            display: flex;
            flex-direction: column;
            gap: 10px;
        }

        .s3-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
        }

        .s3-header h3 {
            font-size: 1rem;
            font-weight: 700;
            color: #f3f4f6;
        }

        .s3-status {
            font-size: 0.85rem;
            color: var(--text-secondary);
            background: rgba(0, 0, 0, 0.2);
            padding: 8px 12px;
            border-radius: 8px;
            word-break: break-all;
        }

        .s3-logs {
            font-size: 0.85rem;
            max-height: 140px;
            overflow-y: auto;
            background: rgba(0, 0, 0, 0.3);
            border-radius: 8px;
            padding: 8px 12px;
        }

        /* Footer System Info */
        footer {
            width: 100%;
            max-width: 540px;
            background: var(--card-bg);
            border: 1px solid var(--card-border);
            border-radius: 14px;
            padding: 14px 20px;
            font-size: 0.8rem;
            color: var(--text-secondary);
            display: grid;
            grid-template-columns: repeat(2, 1fr);
            gap: 10px;
            margin-top: 20px;
        }

        .meta-item {
            display: flex;
            flex-direction: column;
        }

        .meta-label {
            font-size: 0.7rem;
            text-transform: uppercase;
            color: #6b7280;
            letter-spacing: 0.5px;
        }

        .meta-val {
            color: var(--text-primary);
            font-family: 'JetBrains Mono', monospace;
            font-weight: 500;
            white-space: nowrap;
            overflow: hidden;
            text-overflow: ellipsis;
        }
    </style>
</head>
<body>

    <div class="container">
        <header>
            <div class="badge">
                <span class="pulse-dot"></span> AWS ECS FARGATE
            </div>
            <h1>Tic Tac Toe</h1>
            <p class="subtitle">2-Player Turn-Based Battle with S3 Storage</p>
        </header>

        <div class="scoreboard">
            <div class="score-box player-x">
                <span class="score-label">Player X</span>
                <span class="score-value" id="score-x">0</span>
            </div>
            <div class="score-box ties">
                <span class="score-label">Ties</span>
                <span class="score-value" id="score-ties">0</span>
            </div>
            <div class="score-box player-o">
                <span class="score-label">Player O</span>
                <span class="score-value" id="score-o">0</span>
            </div>
        </div>

        <div class="turn-banner" id="status-banner">
            Turn: <span class="symbol-x" id="current-player">Player X</span>
        </div>

        <div class="board" id="board">
            <div class="cell" data-index="0"></div>
            <div class="cell" data-index="1"></div>
            <div class="cell" data-index="2"></div>
            <div class="cell" data-index="3"></div>
            <div class="cell" data-index="4"></div>
            <div class="cell" data-index="5"></div>
            <div class="cell" data-index="6"></div>
            <div class="cell" data-index="7"></div>
            <div class="cell" data-index="8"></div>
        </div>

        <div class="controls">
            <button class="btn btn-primary" onclick="resetGame()">🔄 Next Round</button>
            <button class="btn" onclick="resetScores()">🧹 Reset Scores</button>
        </div>

        <div class="s3-panel">
            <div class="s3-header">
                <h3>🪣 AWS S3 Game Storage & Logs</h3>
                <button class="btn btn-sm" onclick="fetchGameHistory()">🔄 Refresh S3</button>
            </div>
            <div class="s3-status" id="s3-status">
                Bucket: <strong>""" + s3_bucket + """</strong>
            </div>
            <div class="s3-logs" id="s3-logs">
                <em>Loading saved objects from AWS S3...</em>
            </div>
        </div>
    </div>

    <footer>
        <div class="meta-item">
            <span class="meta-label">Host Container</span>
            <span class="meta-val">""" + hostname + """</span>
        </div>
        <div class="meta-item">
            <span class="meta-label">AWS Region</span>
            <span class="meta-val">""" + aws_region + """</span>
        </div>
        <div class="meta-item">
            <span class="meta-label">S3 Storage Bucket</span>
            <span class="meta-val">""" + s3_bucket + """</span>
        </div>
        <div class="meta-item">
            <span class="meta-label">Uptime</span>
            <span class="meta-val">""" + uptime + """</span>
        </div>
    </footer>

    <script>
        let boardState = Array(9).fill('');
        let currentPlayer = 'X';
        let gameActive = true;

        let scores = { X: 0, O: 0, ties: 0 };

        const winPatterns = [
            [0, 1, 2], [3, 4, 5], [6, 7, 8], // Rows
            [0, 3, 6], [1, 4, 7], [2, 5, 8], // Columns
            [0, 4, 8], [2, 4, 6]             // Diagonals
        ];

        const cells = document.querySelectorAll('.cell');
        const statusBanner = document.getElementById('status-banner');
        const scoreXEl = document.getElementById('score-x');
        const scoreOEl = document.getElementById('score-o');
        const scoreTiesEl = document.getElementById('score-ties');

        cells.forEach(cell => {
            cell.addEventListener('click', handleCellClick);
        });

        function handleCellClick(e) {
            const index = e.target.getAttribute('data-index');

            if (boardState[index] !== '' || !gameActive) return;

            boardState[index] = currentPlayer;
            e.target.textContent = currentPlayer;
            e.target.classList.add('taken', currentPlayer.toLowerCase());

            checkResult();
        }

        function checkResult() {
            let roundWon = false;
            let winningCombo = null;

            for (let i = 0; i < winPatterns.length; i++) {
                const [a, b, c] = winPatterns[i];
                if (boardState[a] && boardState[a] === boardState[b] && boardState[a] === boardState[c]) {
                    roundWon = true;
                    winningCombo = winPatterns[i];
                    break;
                }
            }

            if (roundWon) {
                gameActive = false;
                winningCombo.forEach(idx => cells[idx].classList.add('win'));
                scores[currentPlayer]++;
                updateScoreboard();
                const symbolClass = currentPlayer === 'X' ? 'symbol-x' : 'symbol-o';
                statusBanner.innerHTML = `🎉 Player <span class="${symbolClass}">` + currentPlayer + `</span> Wins!`;
                saveGameToS3(currentPlayer);
                return;
            }

            if (!boardState.includes('')) {
                gameActive = false;
                scores.ties++;
                updateScoreboard();
                statusBanner.innerHTML = `🤝 Game Draw!`;
                saveGameToS3('Draw');
                return;
            }

            currentPlayer = currentPlayer === 'X' ? 'O' : 'X';
            const symbolClass = currentPlayer === 'X' ? 'symbol-x' : 'symbol-o';
            statusBanner.innerHTML = `Turn: <span class="${symbolClass}">Player ` + currentPlayer + `</span>`;
        }

        function updateScoreboard() {
            scoreXEl.textContent = scores.X;
            scoreOEl.textContent = scores.O;
            scoreTiesEl.textContent = scores.ties;
        }

        function resetGame() {
            boardState = Array(9).fill('');
            gameActive = true;
            currentPlayer = 'X';
            cells.forEach(cell => {
                cell.textContent = '';
                cell.className = 'cell';
            });
            statusBanner.innerHTML = `Turn: <span class="symbol-x">Player X</span>`;
        }

        function resetScores() {
            scores = { X: 0, O: 0, ties: 0 };
            updateScoreboard();
            resetGame();
        }

        async function saveGameToS3(winner) {
            const statusEl = document.getElementById('s3-status');
            statusEl.innerHTML = `<span style="color: #38bdf8;">⏳ Uploading game log object to AWS S3...</span>`;
            try {
                const res = await fetch('/api/save-game', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        winner: winner,
                        board: boardState,
                        scores: scores
                    })
                });
                const data = await res.json();
                if (data.status === 'success') {
                    statusEl.innerHTML = `✅ Object Created in S3: <code>${data.s3_key}</code>`;
                    fetchGameHistory();
                } else {
                    statusEl.innerHTML = `⚠️ S3 Note: ${data.message}`;
                }
            } catch (err) {
                statusEl.innerHTML = `⚠️ S3 Error: ${err.message}`;
            }
        }

        async function fetchGameHistory() {
            const logsEl = document.getElementById('s3-logs');
            logsEl.innerHTML = `<span style="color: #9ca3af;">Fetching S3 objects...</span>`;
            try {
                const res = await fetch('/api/game-history');
                const data = await res.json();
                if (data.status === 'success' && data.games && data.games.length > 0) {
                    let html = '<ul style="list-style: none; padding: 0; margin: 0;">';
                    data.games.forEach(g => {
                        const winnerTag = g.winner === 'Draw' ? '🤝 Draw' : `🎉 Winner: ${g.winner}`;
                        html += `<li style="padding: 6px 0; border-bottom: 1px solid rgba(255,255,255,0.06); font-size: 0.8rem;">` +
                                `<strong>${g.game_id}</strong> | ${winnerTag} | <span style="color:#9ca3af;">${g.timestamp}</span>` +
                                `</li>`;
                    });
                    html += '</ul>';
                    logsEl.innerHTML = html;
                } else if (data.status === 'success') {
                    logsEl.innerHTML = `<em>No game objects in bucket <strong>${data.bucket}</strong> yet. Play a game to persist data!</em>`;
                } else {
                    logsEl.innerHTML = `<span style="color:#f472b6;">${data.message}</span>`;
                }
            } catch (err) {
                logsEl.innerHTML = `<span style="color:#f472b6;">Failed to load S3 history: ${err.message}</span>`;
            }
        }

        window.addEventListener('DOMContentLoaded', fetchGameHistory);
    </script>
</body>
</html>
"""
    return render_template_string(html_template)

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 80))
    application.run(host='0.0.0.0', port=port, debug=False)
