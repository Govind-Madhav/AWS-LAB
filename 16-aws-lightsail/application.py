from flask import Flask, jsonify, request, render_template_string
import os
import sys
import platform
import socket
from datetime import datetime

application = Flask(__name__)

# Track startup time for uptime calculation
START_TIME = datetime.now()

@application.route('/health', methods=['GET'])
def health_check():
    return jsonify({
        "status": "healthy",
        "service": "aws-lightsail-tic-tac-toe",
        "timestamp": datetime.utcnow().isoformat(),
        "hostname": socket.gethostname()
    }), 200

@application.route('/')
def index():
    # If client requests JSON (e.g. curl or API request)
    if request.accept_mimetypes.accept_json and not request.accept_mimetypes.accept_html:
        return jsonify({
            "service": "AWS Lightsail Tic-Tac-Toe Web App",
            "status": "online",
            "developer": {
                "name": "Govind Madhav",
                "github": "github.com/Govind-Madhav",
                "email": "govindmadhav.work@gmail.com"
            },
            "aws_environment": {
                "service": "AWS Lightsail Instance",
                "region": os.environ.get("AWS_REGION", "us-east-1"),
                "hostname": socket.gethostname()
            },
            "platform": {
                "python_version": platform.python_version(),
                "os": platform.system()
            }
        })

    uptime = str(datetime.now() - START_TIME).split('.')[0]
    hostname = socket.gethostname()
    aws_region = os.environ.get("AWS_REGION", "us-east-1")

    html_template = """<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>AWS Lightsail | 2-Player Tic-Tac-Toe</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;500;600;700;800&family=JetBrains+Mono:wght@400;500&display=swap" rel="stylesheet">
    <style>
        :root {
            --bg-gradient: radial-gradient(circle at 50% 0%, #1e1b4b 0%, #030712 100%);
            --card-bg: rgba(255, 255, 255, 0.03);
            --card-border: rgba(255, 255, 255, 0.08);
            --text-primary: #f3f4f6;
            --text-secondary: #9ca3af;
            --accent-x: #a855f7;
            --accent-o: #06b6d4;
            --accent-gold: #f59e0b;
            --cell-bg: rgba(255, 255, 255, 0.04);
            --cell-hover: rgba(255, 255, 255, 0.08);
            --glow-x: 0 0 20px rgba(168, 85, 247, 0.5);
            --glow-o: 0 0 20px rgba(6, 182, 212, 0.5);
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
            max-width: 520px;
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
            background: rgba(168, 85, 247, 0.1);
            border: 1px solid rgba(168, 85, 247, 0.3);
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
            background-color: #a855f7;
            box-shadow: 0 0 10px #a855f7;
            animation: pulse 2s infinite;
        }

        @keyframes pulse {
            0% { transform: scale(0.95); box-shadow: 0 0 0 0 rgba(168, 85, 247, 0.7); }
            70% { transform: scale(1); box-shadow: 0 0 0 8px rgba(168, 85, 247, 0); }
            100% { transform: scale(0.95); box-shadow: 0 0 0 0 rgba(168, 85, 247, 0); }
        }

        h1 {
            font-size: 2.2rem;
            font-weight: 800;
            background: linear-gradient(135deg, #ffffff 0%, #cbd5e1 100%);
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

        .score-box.player-x { border-color: rgba(168, 85, 247, 0.3); }
        .score-box.player-o { border-color: rgba(6, 182, 212, 0.3); }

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

        .btn:hover {
            background: rgba(255, 255, 255, 0.1);
            border-color: rgba(255, 255, 255, 0.2);
            transform: translateY(-2px);
        }

        .btn-primary {
            background: linear-gradient(135deg, #a855f7 0%, #6366f1 100%);
            border: none;
            color: #ffffff;
            box-shadow: 0 4px 15px rgba(168, 85, 247, 0.3);
        }

        .btn-primary:hover {
            background: linear-gradient(135deg, #c084fc 0%, #4f46e5 100%);
            box-shadow: 0 6px 20px rgba(168, 85, 247, 0.5);
        }

        /* Footer System Info */
        footer {
            width: 100%;
            max-width: 520px;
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
                <span class="pulse-dot"></span> AWS LIGHTSAIL
            </div>
            <h1>Tic Tac Toe</h1>
            <p class="subtitle">2-Player Turn-Based Battle</p>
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
    </div>

    <footer>
        <div class="meta-item">
            <span class="meta-label">Host Instance</span>
            <span class="meta-val">""" + hostname + """</span>
        </div>
        <div class="meta-item">
            <span class="meta-label">AWS Region</span>
            <span class="meta-val">""" + aws_region + """</span>
        </div>
        <div class="meta-item">
            <span class="meta-label">Runtime</span>
            <span class="meta-val">Python """ + platform.python_version() + """</span>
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
                return;
            }

            if (!boardState.includes('')) {
                gameActive = false;
                scores.ties++;
                updateScoreboard();
                statusBanner.innerHTML = `🤝 Game Draw!`;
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
    </script>
</body>
</html>
"""
    return render_template_string(html_template)

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 80))
    application.run(host='0.0.0.0', port=port, debug=False)
